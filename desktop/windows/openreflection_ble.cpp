// SPDX-License-Identifier: GPL-3.0-only
// Private binary stdio adapter for one upload. Never select by name or RSSI.
#include <windows.h>
#include <fcntl.h>
#include <io.h>
#include <atomic>
#include <algorithm>
#include <memory>
#include <winrt/Windows.Devices.Bluetooth.h>
#include <cstdio>
#include <future>
#include <mutex>
#include <thread>
#include <vector>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Devices.Bluetooth.Advertisement.h>
#include <winrt/Windows.Devices.Bluetooth.GenericAttributeProfile.h>
#include <winrt/Windows.Storage.Streams.h>

using namespace winrt;
using namespace Windows::Devices::Bluetooth;
using namespace Windows::Devices::Bluetooth::Advertisement;
using namespace Windows::Devices::Bluetooth::GenericAttributeProfile;
using namespace Windows::Storage::Streams;
using Bytes = std::vector<uint8_t>;
static std::mutex output;
static std::atomic<ULONGLONG> last{GetTickCount64()};

static void send_event(Bytes const& data) {
    std::lock_guard<std::mutex> lock(output);
    putchar(static_cast<int>(data.size() >> 8));
    putchar(static_cast<int>(data.size() & 255));
    if (!data.empty()) fwrite(data.data(), 1, data.size(), stdout);
    fflush(stdout);
}
static Bytes read_buffer(IBuffer const& buffer) {
    Bytes data(buffer.Length());
    DataReader::FromBuffer(buffer).ReadBytes(data);
    return data;
}
struct Match {
    uint64_t address;
    BluetoothAddressType type;
    bool extended;
};
static Match scan(Bytes const& id) {
    auto result = std::make_shared<std::promise<Match>>();
    auto found = result->get_future();
    BluetoothLEAdvertisementWatcher watcher;
    watcher.ScanningMode(BluetoothLEScanningMode::Active);
    watcher.Received([id, result](auto const&, BluetoothLEAdvertisementReceivedEventArgs const& event) {
        try {
            if (!event.IsConnectable()) return;
            for (auto const& item : event.Advertisement().ManufacturerData()) {
                auto bytes = read_buffer(item.Data());
                if (bytes.size() >= id.size() && std::equal(id.begin(), id.end(), bytes.begin())) {
                    result->set_value(Match{event.BluetoothAddress(), event.BluetoothAddressType(),
                                            bytes.size() > id.size()});
                    return;
                }
            }
        } catch (...) {} // Duplicate reports can arrive before Stop.
    });
    watcher.Start();
    auto state = found.wait_for(std::chrono::seconds(18));
    watcher.Stop();
    if (state != std::future_status::ready) throw hresult_error(E_FAIL);
    return found.get();
}
int main() try {
    init_apartment(apartment_type::multi_threaded);
    _setmode(_fileno(stdin), _O_BINARY);
    _setmode(_fileno(stdout), _O_BINARY);
    std::thread([] {
        for (;;) {
            Sleep(1000);
            if (GetTickCount64() - last.load() > 40000) ExitProcess(2);
        }
    }).detach();
    Bytes id(6);
    if (fread(id.data(), 1, id.size(), stdin) != id.size()) return 1;
    auto match = scan(id);
    last = GetTickCount64();
    auto device = BluetoothLEDevice::FromBluetoothAddressAsync(match.address, match.type).get();
    if (!device) return 1;
    auto services = device.GetGattServicesForUuidAsync(
        guid{L"ee8e0001-8a02-4918-919d-e974aebff0a9"}, BluetoothCacheMode::Uncached).get();
    if (services.Status() != GattCommunicationStatus::Success || services.Services().Size() != 1) return 1;
    auto service = services.Services().GetAt(0);
    auto chars = service.GetCharacteristicsForUuidAsync(
        guid{L"ee8e0003-8a02-4918-919d-e974aebff0a9"}, BluetoothCacheMode::Uncached).get();
    if (chars.Status() != GattCommunicationStatus::Success || chars.Characteristics().Size() != 1) return 1;
    auto channel = chars.Characteristics().GetAt(0);
    auto required = GattCharacteristicProperties::Notify | GattCharacteristicProperties::Write;
    if ((channel.CharacteristicProperties() & required) != required) return 1;
    constexpr int fastFlag = 0x8000;
    const bool fast = (channel.CharacteristicProperties() & GattCharacteristicProperties::WriteWithoutResponse)
        == GattCharacteristicProperties::WriteWithoutResponse;
    auto token = channel.ValueChanged([](auto const&, GattValueChangedEventArgs const& args) {
        try {
            auto data = read_buffer(args.CharacteristicValue());
            if (data.empty() || data.size() > 512) ExitProcess(3);
            send_event(data);
        } catch (...) { ExitProcess(3); }
    });
    if (channel.WriteClientCharacteristicConfigurationDescriptorAsync(
            GattClientCharacteristicConfigurationDescriptorValue::Notify).get() != GattCommunicationStatus::Success)
        return 1;
    int limit = (std::min)(512, static_cast<int>(service.Session().MaxPduSize()) - 3);
    if (limit < 20) return 1;
    {
        std::lock_guard<std::mutex> lock(output);
        putchar((limit | (fast ? fastFlag : 0)) >> 8);
        putchar(limit & 255);
        putchar(match.extended ? 1 : 0);
        fflush(stdout);
    }
    for (;;) {
        int hi = getchar(), lo = getchar();
        if (hi < 0 || lo < 0) return 1;
        const int header = hi * 256 + lo;
        if (!header) break;
        const bool quick = (header & fastFlag) != 0;
        const int length = header & 0x7fff;
        if (!length || (quick && !fast)) return 1;
        if (length > limit) return 1;
        Bytes packet(length);
        if (fread(packet.data(), 1, length, stdin) != packet.size()) return 1;
        DataWriter writer;
        writer.WriteBytes(packet);
        // Wait for local completion even when no remote ATT response is required.
        const auto mode = quick ? GattWriteOption::WriteWithoutResponse : GattWriteOption::WriteWithResponse;
        if (channel.WriteValueAsync(writer.DetachBuffer(), mode).get()
                != GattCommunicationStatus::Success) return 1;
        last = GetTickCount64();
        send_event({});
    }
    channel.ValueChanged(token);
    service.Close();
    device.Close();
    return 0;
} catch (...) { return 1; }
