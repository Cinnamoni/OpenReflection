// SPDX-License-Identifier: GPL-3.0-only
part of 'main.dart';

/// A bounded, keyboard-traversable desktop form. Keep actions outside the
/// scrolling body, but allow wrapping at narrow widths and large text sizes.
class DesktopFormDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget> actions;
  final double width;
  const DesktopFormDialog({super.key,required this.title,required this.content,
    required this.actions,this.width=520});

  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final scale=MediaQuery.textScalerOf(context).scale(16)/16;
    final height=MediaQuery.sizeOf(context).height-MediaQuery.viewInsetsOf(context).vertical-24;
    // A fixed action row can leave only a few pixels for the form at
    // short heights or large text scales. Let the entire form scroll in
    // those cases, keeping even wrapped actions reachable.
    if(height<300||height<210*scale)return Dialog(
      key:const ValueKey('windows-form-dialog'),
      insetPadding:_WinSpace.panelInsets,
      child:SizedBox(width:width+2*_WinSpace.group,child:SingleChildScrollView(
        padding:_WinSpace.pageInsets,
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(title,style:theme.textTheme.titleLarge),
          const SizedBox(height:12),content,const SizedBox(height:12),
          for(final action in actions)Padding(padding:const EdgeInsets.only(top:8),child:action),
        ]),
      )),
    );
    return AlertDialog(
      key:const ValueKey('windows-form-dialog'),scrollable:true,
      insetPadding:_WinSpace.panelInsets,
      titlePadding:const EdgeInsets.fromLTRB(16,16,16,8),
      contentPadding:const EdgeInsets.fromLTRB(16,8,16,8),
      actionsPadding:const EdgeInsets.fromLTRB(12,8,12,16),
      actionsOverflowButtonSpacing:_WinSpace.related,
      actionsOverflowDirection:VerticalDirection.down,
      title:Text(title,style:theme.textTheme.titleLarge),
      content:SizedBox(width:width,child:content),actions:actions,
    );
  }
}

/// Explicit recovery fallback: closing or cancelling keeps the unsaved edit.
class WindowsRendererRecoveryDialog extends StatelessWidget {
  const WindowsRendererRecoveryDialog({super.key});

  @override Widget build(BuildContext context){
    final theme=Theme.of(context),colors=theme.colorScheme;
    return DesktopFormDialog(title:tr('Could not recover the photo'),width:420,
      content:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        ExcludeSemantics(child:_StudioIcon(Icons.warning_amber_rounded,
          size:_WinSpace.icon,color:colors.error)),
        const SizedBox(width:_WinSpace.related),
        Expanded(child:Text(tr('Returning Home discards this unsaved edit.'),
          key:const ValueKey('windows-renderer-recovery-warning'),style:theme.textTheme.bodyMedium)),
      ]),
      actions:[
        TextButton(key:const ValueKey('windows-renderer-recovery-cancel'),
          autofocus:true,onPressed:()=>Navigator.pop(context,false),child:Text(tr('Cancel'))),
        FilledButton(key:const ValueKey('windows-renderer-recovery-home'),
          style:FilledButton.styleFrom(backgroundColor:colors.error,foregroundColor:colors.onError),
          onPressed:()=>Navigator.pop(context,true),child:Text(tr('Return Home'))),
      ]);
  }
}

/// Desktop tool routes use the existing dialog lifecycle, rather than a
/// touch-oriented sheet. The caller owns tool state and route succession.
Future<T?> _desktopToolDialog<T>(BuildContext context,WidgetBuilder content,
    {required bool conserveMotion,double width=620,bool fullHeight=false})=>
  _motionActionDialog<T>(context,(ctx)=>Dialog(
    key:const ValueKey('windows-tool-dialog'),
    insetPadding:_WinSpace.panelInsets,
    child:LayoutBuilder(builder:(ctx,box){
      final available=MediaQuery.sizeOf(ctx);
      return SizedBox(width:math.min(width,available.width-24),
        height:fullHeight?math.max(0,math.min(available.height-24,box.maxHeight)):null,
        child:content(ctx));
    })),conserveMotion:conserveMotion);

/// Keep the native mobile route and its animation options on touch devices.
/// Desktop dialogs share the same result type and wait for dismissal.
Future<T?> _adaptiveTool<T>({required BuildContext context,required WidgetBuilder builder,
  bool useSafeArea=false,bool isScrollControlled=false,bool? showDragHandle,
  AnimationStyle? sheetAnimationStyle,Color? backgroundColor,BoxConstraints? constraints,
  bool enableDrag=true}){
  if(!_desktop)return showModalBottomSheet<T>(context:context,builder:builder,
    useSafeArea:useSafeArea||isScrollControlled,isScrollControlled:isScrollControlled,showDragHandle:showDragHandle,
    sheetAnimationStyle:sheetAnimationStyle,backgroundColor:backgroundColor,
    constraints:constraints??const BoxConstraints(maxWidth:640),enableDrag:enableDrag);
  return _desktopToolDialog<T>(context,builder,
    width:constraints?.maxWidth??640,fullHeight:constraints!=null,
    conserveMotion:sheetAnimationStyle==AnimationStyle.noAnimation);
}
