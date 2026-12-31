// SPDX-License-Identifier: GPL-3.0-only
// Windows radio adapter. Frame messages are opaque to this process.
#define NOMINMAX
#include <windows.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Devices.Bluetooth.h>
#include <winrt/Windows.Devices.Bluetooth.Advertisement.h>
#include <winrt/Windows.Devices.Bluetooth.GenericAttributeProfile.h>
#include <winrt/Windows.Storage.Streams.h>
#include <algorithm>
#include <array>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fcntl.h>
#include <io.h>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <thread>
#include <vector>

using namespace winrt;
using namespace Windows::Devices::Bluetooth;
using namespace Windows::Devices::Bluetooth::Advertisement;
using namespace Windows::Devices::Bluetooth::GenericAttributeProfile;
using namespace Windows::Storage::Streams;
using namespace std::chrono_literals;

namespace {
using Identity = std::array<uint8_t, 6>;
constexpr uint16_t failure = 0xffff, without_response = 0x8000;
constexpr guid service_id{0xee8e0001, 0x8a02, 0x4918, {0x91,0x9d,0xe9,0x74,0xae,0xbf,0xf0,0xa9}};
constexpr guid channel_id{0xee8e0003, 0x8a02, 0x4918, {0x91,0x9d,0xe9,0x74,0xae,0xbf,0xf0,0xa9}};

void require(bool condition) {
    if (!condition) throw std::runtime_error("radio operation failed");
}
void read_exact(uint8_t* data, size_t size) {
    require(std::fread(data, 1, size, stdin) == size);
}
uint16_t read_word() {
    uint8_t bytes[2];
    read_exact(bytes, 2);
    return static_cast<uint16_t>((bytes[0] << 8) | bytes[1]);
}
void write_word(uint16_t value) {
    uint8_t bytes[]{static_cast<uint8_t>(value >> 8), static_cast<uint8_t>(value)};
    require(std::fwrite(bytes, 1, 2, stdout) == 2);
}
std::vector<uint8_t> bytes_of(IBuffer const& b) {
    std::vector<uint8_t> bytes(b.Length());
    if (!bytes.empty()) DataReader::FromBuffer(b).ReadBytes(bytes);
    return bytes;
}

struct Discovery {
    std::mutex mutex;
    std::condition_variable changed;
    bool found = false, stopped = false, extended = false;
    uint64_t address = 0;
    BluetoothAddressType type = BluetoothAddressType::Unspecified;
};

std::shared_ptr<Discovery> discover(Identity id) {
    auto result = std::make_shared<Discovery>();
    BluetoothLEAdvertisementWatcher watcher;
    watcher.ScanningMode(BluetoothLEScanningMode::Active);
    auto received = watcher.Received(auto_revoke, [result, id](auto const&, auto const& args) {
        try {
            auto kind = args.AdvertisementType();
            bool connectable = args.IsConnectable() ||
                kind == BluetoothLEAdvertisementType::ConnectableUndirected ||
                kind == BluetoothLEAdvertisementType::ConnectableDirected;
            if (!connectable || args.BluetoothAddressType() == BluetoothAddressType::Unspecified) return;
            for (auto const& manufacturer : args.Advertisement().ManufacturerData()) {
                auto bytes = bytes_of(manufacturer.Data());
                if (bytes.size() < id.size() || !std::equal(id.begin(), id.end(), bytes.begin())) continue;
                std::lock_guard<std::mutex> guard(result->mutex);
                if (result->found || result->stopped) return;
                result->address = args.BluetoothAddress();
                result->type = args.BluetoothAddressType();
                result->extended = bytes.size() > id.size();
                result->found = true;
                result->changed.notify_one();
                return;
            }
        } catch (...) { /* Malformed advertisements are not candidates. */ }
    });
    auto stopped = watcher.Stopped(auto_revoke, [result](auto const&, auto const&) {
        std::lock_guard<std::mutex> guard(result->mutex);
        result->stopped = true;
        result->changed.notify_one();
    });
    watcher.Start();
    {
        std::unique_lock<std::mutex> lock(result->mutex);
        result->changed.wait_for(lock, 18s, [&] { return result->found || result->stopped; });
        result->stopped = true;
    }
    watcher.Stop();
    require(result->found);
    return result;
}

// Serialize stdout frames across notification and command-completion threads.
// The host owns deadlines and can terminate this process if WinRT stalls.
struct Events {
    std::mutex mutex;
    bool ready = false, closing = false, failed = false, in_group = false;
    void emit(uint16_t word, std::vector<uint8_t> const& payload = {}) {
        write_word(word);
        if (!payload.empty()) require(std::fwrite(payload.data(), 1, payload.size(), stdout) == payload.size());
        require(std::fflush(stdout) == 0);
    }
    void fail_locked() {
        if (failed || closing) return;
        failed = true;
        if (ready) emit(failure);
    }
    void notification(IBuffer const& buffer) noexcept {
        try {
            std::lock_guard<std::mutex> guard(mutex);
            if (closing || failed) return;
            if (!ready || in_group || buffer.Length() < 2 || buffer.Length() > 512) {
                fail_locked(); return;
            }
            auto bytes = bytes_of(buffer);
            emit(static_cast<uint16_t>(bytes.size()), bytes);
        } catch (...) {
            std::lock_guard<std::mutex> guard(mutex);
            failed = true;
        }
    }
    void disconnected() noexcept {
        try {
            std::lock_guard<std::mutex> guard(mutex);
            if (ready) fail_locked();
        } catch (...) {}
    }
};

bool supports(GattCharacteristicProperties properties, GattCharacteristicProperties flag) {
    return (static_cast<uint32_t>(properties) & static_cast<uint32_t>(flag)) != 0;
}

void transfer(Identity const& id, bool adaptive) {
    auto selected = discover(id);
    auto device = BluetoothLEDevice::FromBluetoothAddressAsync(selected->address, selected->type).get();
    require(device != nullptr);
    auto session = GattSession::FromDeviceIdAsync(device.BluetoothDeviceId()).get();
    require(session != nullptr);
    session.MaintainConnection(true);
    auto services = device.GetGattServicesForUuidAsync(service_id, BluetoothCacheMode::Uncached).get();
    require(services.Status() == GattCommunicationStatus::Success && services.Services().Size() == 1);
    auto service = services.Services().GetAt(0);
    auto characteristics = service.GetCharacteristicsForUuidAsync(channel_id, BluetoothCacheMode::Uncached).get();
    require(characteristics.Status() == GattCommunicationStatus::Success && characteristics.Characteristics().Size() == 1);
    auto channel = characteristics.Characteristics().GetAt(0);
    auto flags = channel.CharacteristicProperties();
    require(supports(flags, GattCharacteristicProperties::Write) && supports(flags, GattCharacteristicProperties::Notify));
    bool fast_supported = supports(flags, GattCharacteristicProperties::WriteWithoutResponse);
    bool grouped = adaptive && fast_supported;
    auto events = std::make_shared<Events>();
    auto notifications = channel.ValueChanged(auto_revoke, [events](auto const&, auto const& args) {
        events->notification(args.CharacteristicValue());
    });
    auto disconnected = device.ConnectionStatusChanged(auto_revoke, [events](auto const& sender, auto const&) {
        try {
            if (sender.ConnectionStatus() == BluetoothConnectionStatus::Disconnected) events->disconnected();
        } catch (...) { events->disconnected(); }
    });
    require(channel.WriteClientCharacteristicConfigurationDescriptorAsync(
        GattClientCharacteristicConfigurationDescriptorValue::Notify).get() == GattCommunicationStatus::Success);

    // PDU is negotiated by Windows; allow the extended-start limit to settle.
    for (int i = 0; selected->extended && session.MaxPduSize() < 39 && i < 20; ++i)
        std::this_thread::sleep_for(100ms);
    int limit = std::min(512, static_cast<int>(session.MaxPduSize()) - 3);
    require(limit >= 20);
    {
        std::lock_guard<std::mutex> guard(events->mutex);
        require(!events->failed && device.ConnectionStatus() == BluetoothConnectionStatus::Connected);
        write_word(static_cast<uint16_t>(limit | (fast_supported ? without_response : 0) | (grouped ? 0x4000 : 0)));
        require(std::fputc(selected->extended ? 1 : 0, stdout) != EOF);
        require(std::fflush(stdout) == 0);
        events->ready = true;
    }
    for (;;) {
        uint16_t request = read_word();
        if (request == 0) break;
        bool batch = (request & 0x4000) != 0;
        bool quick = (request & without_response) != 0;
        int count = batch ? (request & 0x3fff) : 1;
        require(!quick || fast_supported);
        require(!batch || (quick && grouped && count >= 2 && count <= 4));
        std::array<std::vector<uint8_t>, 4> packets;
        for (int i = 0; i < count; ++i) {
            int size = batch ? read_word() : (request & 0x7fff);
            require(size >= 2 && size <= limit);
            packets[i].resize(size);
            read_exact(packets[i].data(), packets[i].size());
        }
        {
            std::lock_guard<std::mutex> guard(events->mutex);
            require(!events->failed);
            events->in_group = batch;
        }
        for (int i = 0; i < count; ++i) {
            DataWriter writer;
            writer.WriteBytes(packets[i]);
            require(channel.WriteValueAsync(writer.DetachBuffer(),
                quick ? GattWriteOption::WriteWithoutResponse : GattWriteOption::WriteWithResponse).get()
                    == GattCommunicationStatus::Success);
            std::lock_guard<std::mutex> guard(events->mutex);
            require(!events->failed);
            if (i + 1 == count) {
                events->in_group = false;
                events->emit(0);
            }
        }
    }
    {
        std::lock_guard<std::mutex> guard(events->mutex);
        events->closing = true;
    }
    notifications.revoke();
    disconnected.revoke();
    session.MaintainConnection(false);
    service.Close();
    session.Close();
    device.Close();
}
} // namespace

int main(int argc, char** argv) {
    try {
        require(_setmode(_fileno(stdin), _O_BINARY) != -1);
        require(_setmode(_fileno(stdout), _O_BINARY) != -1);
        winrt::init_apartment(winrt::apartment_type::multi_threaded);
        Identity id{};
        read_exact(id.data(), id.size());
        transfer(id, argc == 2 && std::strcmp(argv[1], "--adaptive") == 0);
        return 0;
    } catch (...) {
        // Never log identifiers, payloads or OS exception details.
        return 1;
    }
}
