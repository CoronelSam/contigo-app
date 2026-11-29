import 'package:flutter/material.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

Map<String,dynamic> _map(dynamic value)=>value is Map?Map<String,dynamic>.from(value):<String,dynamic>{};
List<Map<String,dynamic>> _list(dynamic value)=>value is List
  ?value.whereType<Map>().map(_map).toList():<Map<String,dynamic>>[];
String _text(dynamic value,[String fallback='No disponible'])=>
  value==null||value.toString().trim().isEmpty?fallback:value.toString();
void _next(BuildContext context,Widget page)=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>page));
Widget _step(int n,String title,String subtitle,IconData icon)=>FamilyStepHeader(
  screen:n,title:title,subtitle:subtitle,icon:icon);
Widget _tile(String title,IconData icon,VoidCallback onTap)=>Card(child:ListTile(
  leading:Icon(icon,color:ContigoColors.vino),title:Text(title),
  trailing:const Icon(Icons.chevron_right),onTap:onTap));

class AdminHomePage extends StatelessWidget {
  final Session session;
  const AdminHomePage({super.key,required this.session});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Administrador',
    actions:[IconButton(onPressed:session.signOut,tooltip:'Cerrar sesión',icon:const Icon(Icons.logout))],
    child:ListView(padding:const EdgeInsets.all(18),children:[
      _step(51,'Panel del administrador','Accede a las herramientas de administración.',Icons.admin_panel_settings_outlined),
      const SizedBox(height:14),
      const ContigoPanel(color:ContigoColors.azul,
        child:Text('Los indicadores generales de usuarios, solicitudes y documentos no tienen un endpoint administrativo de resumen en el backend revisado. No se muestran cifras ficticias.')),
      const SizedBox(height:16),
      _tile('52 · Administración de usuarios',Icons.people_alt_outlined,
        ()=>_next(context,const AdminUsersPage())),
      _tile('53 · Roles y permisos',Icons.security_outlined,
        ()=>_next(context,const AdminRolesPage())),
      _tile('54 · Catálogos de documentos',Icons.folder_copy_outlined,
        ()=>_next(context,AdminCatalogsPage(session:session))),
      _tile('55 · Plantillas oficiales',Icons.picture_as_pdf_outlined,
        ()=>_next(context,AdminTemplatesPage(session:session))),
      _tile('56 · Reportes y estadísticas',Icons.bar_chart_outlined,
        ()=>_next(context,AdminReportsPage(session:session))),
    ]));
}

class AdminUsersPage extends StatelessWidget {
  const AdminUsersPage({super.key});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Usuarios',child:
    ListView(padding:const EdgeInsets.all(18),children:[
      _step(52,'Administración de usuarios','Gestión de cuentas y estados.',Icons.manage_accounts_outlined),
      const SizedBox(height:14),
      const ContigoPanel(color:ContigoColors.amarillo,
        child:Text('Vista de diseño. El backend disponible no expone una ruta de administración de usuarios. '
          'Crear, desactivar y cambiar cuentas estará disponible cuando exista un contrato autorizado.')),
      const SizedBox(height:14),
      const Card(child:ListTile(leading:Icon(Icons.search),title:Text('Buscar usuario'),
        subtitle:Text('Pendiente de conexión'))),
      const Card(child:ListTile(leading:Icon(Icons.person_add_alt_1),title:Text('Agregar usuario'),
        subtitle:Text('Acción deshabilitada para evitar cambios no autorizados'))),
    ]));
}

class AdminRolesPage extends StatelessWidget {
  const AdminRolesPage({super.key});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Roles y permisos',child:
    ListView(padding:const EdgeInsets.all(18),children:[
      _step(53,'Roles y permisos','Perfiles del flujo de atención.',Icons.security_outlined),
      const SizedBox(height:14),
      for(final role in const ['Familia','Voluntario','Coordinador','Administrador'])
        Card(child:ListTile(leading:const Icon(Icons.shield_outlined,color:ContigoColors.vino),
          title:Text(role),subtitle:const Text('Rol definido en el flujo de CONTIGO'))),
      const ContigoPanel(color:ContigoColors.amarillo,
        child:Text('Los cambios de permisos requieren endpoints administrativos. '
          'Este listado es descriptivo y no modifica roles del backend.')),
    ]));
}

class AdminCatalogsPage extends StatelessWidget {
  final Session session;
  const AdminCatalogsPage({super.key,required this.session});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Catálogos',child:
    ListView(padding:const EdgeInsets.all(18),children:[
      _step(54,'Catálogos de documentos','Consulta y configuración de recursos.',Icons.folder_open_outlined),
      const SizedBox(height:12),
      const ContigoPanel(color:ContigoColors.azul,
        child:Text('La edición del catálogo de tipos de documento no está expuesta en la API revisada. '
          'Sí existen herramientas para proveedores locales y reglas de ruta.')),
      const SizedBox(height:14),
      _tile('Proveedores locales',Icons.local_hospital_outlined,
        ()=>_next(context,AdminResourcesPage(session:session,
          title:'Proveedores locales',path:'/admin/proveedores-locales',screen:54))),
      _tile('Reglas de ruta',Icons.alt_route_outlined,
        ()=>_next(context,AdminResourcesPage(session:session,
          title:'Reglas de ruta',path:'/admin/reglas-ruta',screen:54))),
      _tile('Plantillas oficiales',Icons.picture_as_pdf_outlined,
        ()=>_next(context,AdminTemplatesPage(session:session))),
    ]));
}

class AdminResourcesPage extends StatelessWidget {
  final Session session;
  final String title,path;
  final int screen;
  const AdminResourcesPage({super.key,required this.session,
    required this.title,required this.path,required this.screen});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:title,child:
    FutureBuilder<dynamic>(future:session.api.get(path),builder:(context,snap){
      if(snap.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      if(snap.hasError)return Center(child:ErrorNotice(snap.error.toString()));
      final data=snap.data;
      final rows=_list(data is List?data:_map(data)['reglas']);
      return ListView(padding:const EdgeInsets.all(18),children:[
        _step(screen,title,'Información registrada en la API.',Icons.list_alt_outlined),
        const SizedBox(height:12),
        if(rows.isEmpty)const ContigoPanel(color:ContigoColors.azul,
          child:Text('La API respondió, pero no se encontraron entradas en este formato.')),
        ...rows.map((row)=>Card(child:ListTile(
          title:Text(_text(row['nombre'],_text(row['codigo'],_text(row['id'])))),
          subtitle:Text('Estado: ${_text(row['activo'],_text(row['activa']))}')))),
      ]);
    }));
}

class AdminTemplatesPage extends StatelessWidget {
  final Session session;
  const AdminTemplatesPage({super.key,required this.session});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Plantillas',child:
    FutureBuilder<dynamic>(future:session.api.get('/admin/plantillas'),builder:(context,snap){
      if(snap.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      if(snap.hasError)return ListView(padding:const EdgeInsets.all(18),children:[
        _step(55,'Plantillas oficiales','Documentos de base para los paquetes.',Icons.picture_as_pdf_outlined),
        ErrorNotice(snap.error.toString())]);
      final rows=_list(snap.data);
      return ListView(padding:const EdgeInsets.all(18),children:[
        _step(55,'Plantillas oficiales','Consulta las plantillas activas y sus versiones.',Icons.picture_as_pdf_outlined),
        const SizedBox(height:12),
        const ContigoPanel(color:ContigoColors.azul,
          child:Text('No se permite reemplazar los PDF oficiales desde esta interfaz. '
            'El alta de nuevas plantillas necesita carga multipart y revisión del mapeo de campos.')),
        const SizedBox(height:14),
        if(rows.isEmpty)const Text('No hay plantillas registradas.'),
        ...rows.map((t)=>Card(child:ListTile(
          leading:const Icon(Icons.picture_as_pdf_outlined,color:ContigoColors.vino),
          title:Text(_text(t['nombre'],_text(t['codigo']))),
          subtitle:Text('Versión ${_text(t['version'])} · ${t['activa']==true?'Activa':'Inactiva'}')))),
      ]);
    }));
}

class AdminReportsPage extends StatelessWidget {
  final Session session;
  const AdminReportsPage({super.key,required this.session});
  @override Widget build(BuildContext context)=>ContigoScaffold(title:'Reportes',
    child:ListView(padding:const EdgeInsets.all(18),children:[
      _step(56,'Reportes y estadísticas','Indicadores de gestión y revisión administrativa.',Icons.bar_chart_outlined),
      const SizedBox(height:14),
      const ContigoPanel(color:ContigoColors.amarillo,
        child:Text('El backend consultado no publica un endpoint de estadísticas administrativas generales. '
          'Los gráficos se habilitarán al contar con datos agregados autorizados.')),
      const SizedBox(height:14),
      const Card(child:ListTile(leading:Icon(Icons.analytics_outlined),
        title:Text('Solicitudes por estado'),subtitle:Text('Pendiente de datos agregados'))),
      const Card(child:ListTile(leading:Icon(Icons.people_outline),
        title:Text('Usuarios por rol'),subtitle:Text('Pendiente de datos agregados'))),
      const Card(child:ListTile(leading:Icon(Icons.list_alt_outlined),
        title:Text('Bitácora administrativa'),subtitle:Text('Sin endpoint global en la API disponible'))),
    ]));
}
