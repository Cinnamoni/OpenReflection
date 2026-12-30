// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

// Authoritative readback from the Windows renderer, not the UI's processor
// count. Malformed/legacy responses disable the setting rather than inventing
// an effective limit or silently applying a different choice.
const _desktopCpuChoices=[0,1,2,3,4];
const _desktopCpuLabels={
  0:'Automatic',1:'1 render thread',2:'2 render threads',
  3:'3 render threads',4:'4 render threads',
};
String _effectiveCpuLabel(int count)=>count<=4?tr(_desktopCpuLabels[count]!):
    trFormat('{count} render threads',{'count':count});

class _DesktopCpuStatus{
  final int limit,effective,maximum;
  const _DesktopCpuStatus(this.limit,this.effective,this.maximum);
  static _DesktopCpuStatus? from(Object? raw){
    if(raw is! Map)return null;
    final limit=raw['limit'],effective=raw['effective'],maximum=raw['maximum'];
    if(limit is! int||!_desktopCpuChoices.contains(limit)||effective is! int||
        maximum is! int||maximum<1||maximum>6||effective<1||effective>maximum||
        (limit!=0&&effective>limit))return null;
    return _DesktopCpuStatus(limit,effective,maximum);
  }
}
