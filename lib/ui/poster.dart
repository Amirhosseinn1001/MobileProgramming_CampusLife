import 'dart:io';
import 'package:flutter/material.dart';
//import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../data/campus.dart';
import 'ui_text.dart';

Future<String?> choosePoster(BuildContext context) async {
  final t=UiText(context);
  try {
    final image=null; //await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:1600,maxHeight:1600,imageQuality:85);
    if(image==null) return null;
    if(await image.length()>8*1024*1024) throw const FormatException();
    return image.path;
  } catch (_) {
    if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('تصویر انتخاب نشد. یک تصویر زیر ۸ مگابایت امتحان کنید.','Try another image under 8 MB.'))));
    return null;
  }
}

Future<String> keepPoster(String path) async {
  final dir=await getApplicationDocumentsDirectory();
  final copy=await File(path).copy('${dir.path}/poster_${uid()}.img');
  return copy.path;
}

Future<void> discardPoster(String path) async {
  if(path.isEmpty) return;
  try {
    final dir=await getApplicationDocumentsDirectory();
    final file=File(path);
    if(file.parent.path==dir.path && RegExp(r'^poster_\d+\.img$').hasMatch(file.uri.pathSegments.last)) await file.delete();
  } on FileSystemException { /* Already unavailable. */ }
}

class Poster extends StatelessWidget {
  const Poster(this.path,{super.key});
  final String path;
  @override Widget build(BuildContext context){
    final t=UiText(context);
    Widget image()=>Image.file(File(path),fit:BoxFit.contain,semanticLabel:t('پوستر رویداد','Event poster'),errorBuilder:(_,error,stack)=>Text(t('پوستر در دسترس نیست','Poster unavailable')));
    return Center(child:InkWell(onTap:()=>showDialog<void>(context:context,builder:(dialog)=>Dialog.fullscreen(child:SafeArea(child:Column(children:[const Align(alignment:AlignmentDirectional.centerEnd,child:CloseButton()),Expanded(child:InteractiveViewer(maxScale:5,child:Center(child:image())))])))),child:ConstrainedBox(constraints:const BoxConstraints(maxHeight:240),child:image())));
  }
}
