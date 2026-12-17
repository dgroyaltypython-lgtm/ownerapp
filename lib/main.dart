import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';

const navy = Color(0xFF07111F);
const blue = Color(0xFF129BFF);
const cyan = Color(0xFF00D5FF);
const silver = Color(0xFFE8EDF5);
const green = Color(0xFF39D98A);
final money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

void main() => runApp(const OwnerApp());

class OwnerApp extends StatelessWidget {
  const OwnerApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'RR DigitalForge Owner', debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: navy,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark, surface: const Color(0xFF111E30)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white.withOpacity(.055),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(.12))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: blue)),
      ),
    ), home: const OwnerGate(),
  );
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child; final EdgeInsets padding;
  @override Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: LinearGradient(colors: [const Color(0xFF1B2A40).withOpacity(.92), const Color(0xFF0D192A).withOpacity(.97)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: Colors.white.withOpacity(.11)),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(.2), blurRadius: 20, offset: const Offset(0, 8))],
    ), child: child,
  );
}

class OwnerGate extends StatefulWidget { const OwnerGate({super.key}); @override State<OwnerGate> createState() => _OwnerGateState(); }
class _OwnerGateState extends State<OwnerGate> {
  String server = '', token = '';
  bool loading = true;
  @override void initState() { super.initState(); _restore(); }
  Future<void> _restore() async {
    final p = SharedPreferencesAsync();
    final s = await p.getString('owner_server') ?? '';
    const secure = FlutterSecureStorage();
    final t = await secure.read(key: 'owner_token') ?? '';
    if (!mounted) return;
    setState(() { server = s; token = t; loading = false; });
    if (s.isNotEmpty && t.isNotEmpty) {
      try { await OwnerApi(s, token: t).request('GET', '/api/mobile/owner/me'); }
      catch (_) { await secure.delete(key: 'owner_token'); if (mounted) setState(() => token = ''); }
    }
  }
  Future<void> _signedIn(String s, String t) async {
    final p = SharedPreferencesAsync(); await p.setString('owner_server', s); await const FlutterSecureStorage().write(key: 'owner_token', value: t);
    if (mounted) setState(() { server = s; token = t; });
  }
  Future<void> _signOut() async { await const FlutterSecureStorage().delete(key: 'owner_token'); if (mounted) setState(() => token = ''); }
  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return token.isNotEmpty ? OwnerWorkspace(server: server, token: token, onSignOut: _signOut) : OwnerLogin(initialServer: server, onSignedIn: _signedIn);
  }
}

class OwnerLogin extends StatefulWidget {
  const OwnerLogin({super.key, required this.initialServer, required this.onSignedIn});
  final String initialServer; final Future<void> Function(String, String) onSignedIn;
  @override State<OwnerLogin> createState() => _OwnerLoginState();
}
class _OwnerLoginState extends State<OwnerLogin> {
  late final TextEditingController serverCtrl = TextEditingController(
    text: widget.initialServer.isEmpty
        ? 'https://rrdigitalforge.pythonanywhere.com'
        : widget.initialServer,
  );
  final userCtrl = TextEditingController(); final passCtrl = TextEditingController();
  bool busy = false; bool obscure = true;
  @override void dispose() { serverCtrl.dispose(); userCtrl.dispose(); passCtrl.dispose(); super.dispose(); }
  Future<void> _login() async {
    final url = serverCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || !(uri.scheme == 'https' || uri.host == '127.0.0.1' || uri.host == '10.0.2.2' || uri.host == 'localhost')) { _toast('Enter your CRM HTTPS address.'); return; }
    setState(() => busy = true);
    try {
      final data = await OwnerApi(url).login(userCtrl.text.trim(), passCtrl.text);
      await widget.onSignedIn(url, data['token'] as String);
    } catch (e) { _toast(e.toString().replaceFirst('Exception: ', '')); }
    if (mounted) setState(() => busy = false);
  }
  void _toast(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override Widget build(BuildContext context) => Scaffold(
    body: Container(decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment.topRight, radius: 1.2, colors: [Color(0xFF153D68), navy, Color(0xFF050B13)])),
      child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: SizedBox(width: 110, height: 110, child: Image.asset('assets/rr_digitalforge_logo.png', fit: BoxFit.contain))),
        const SizedBox(height: 12), const Text('RR DIGITALFORGE', textAlign: TextAlign.center, style: TextStyle(color: silver, letterSpacing: 2, fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 4), const Text('OWNER CONTROL CENTRE', textAlign: TextAlign.center, style: TextStyle(color: cyan, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 26), TextField(controller: serverCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'CRM server HTTPS URL', prefixIcon: Icon(Icons.cloud_outlined), hintText: 'https://crm.yourdomain.com')),
        const SizedBox(height: 14), TextField(controller: userCtrl, decoration: const InputDecoration(labelText: 'Administrator username', prefixIcon: Icon(Icons.person_outline))),
        const SizedBox(height: 14), TextField(controller: passCtrl, obscureText: obscure, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
        const SizedBox(height: 20), FilledButton.icon(onPressed: busy ? null : _login, icon: busy ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.login), label: const Text('Sign in to CRM'), style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(52))),
        const SizedBox(height: 12), const Text('Uses your existing RR DigitalForge CRM administrator account. Connect only to your secured HTTPS server.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
      ]))))),
    ),
  );
}

class OwnerWorkspace extends StatefulWidget {
  const OwnerWorkspace({super.key, required this.server, required this.token, required this.onSignOut});
  final String server, token; final Future<void> Function() onSignOut;
  @override State<OwnerWorkspace> createState() => _OwnerWorkspaceState();
}
class _OwnerWorkspaceState extends State<OwnerWorkspace> {
  late final OwnerApi api = OwnerApi(widget.server, token: widget.token);
  int index = 0; Map<String,dynamic> dash = {}; bool loading = true; String? error;
  @override void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    setState(() { loading = true; error = null; });
    try { final data = await api.dashboard(); if (mounted) setState(() { dash = data; loading = false; }); }
    catch(e) { if(mounted) setState(() {error = e.toString(); loading = false;}); }
  }
  String get title => ['Overview', 'Service Tickets', 'Leads & Payments', 'Live Technicians'][index];
  @override Widget build(BuildContext context) {
    final pages = [
      _DashboardPage(api: api, dash: dash, loading: loading, error: error, onRefresh: refresh, onTicket: (t) => _openTicket(t)),
      _TicketListPage(api: api, onChanged: refresh, onOpen: _openTicket),
      _LeadListPage(api: api),
      _LiveMapPage(api: api),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(backgroundColor: navy, title: Text('RR DIGITALFORGE  /  $title', style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .8, fontSize: 15)), actions: [IconButton(onPressed: () async { final uri = Uri.parse('${widget.server.replaceAll(RegExp(r'/+$'), '')}/'); await launchUrl(uri, mode: LaunchMode.externalApplication); }, tooltip: 'Open full web CRM', icon: const Icon(Icons.open_in_browser)), IconButton(onPressed: _companySettings, tooltip: 'Company profile', icon: const Icon(Icons.business_outlined)), IconButton(onPressed: () async { await widget.onSignOut(); }, tooltip: 'Sign out', icon: const Icon(Icons.logout))]),
      body: Container(decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment.topRight, radius: 1.3, colors: [Color(0xFF112D4E), navy, Color(0xFF050B13)])), child: Row(children: [
        if (wide) NavigationRail(backgroundColor: Colors.transparent, selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v), labelType: NavigationRailLabelType.all, destinations: const [NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Overview')), NavigationRailDestination(icon: Icon(Icons.confirmation_number_outlined), selectedIcon: Icon(Icons.confirmation_number), label: Text('Tickets')), NavigationRailDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: Text('Leads')), NavigationRailDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: Text('Live Map'))]),
        Expanded(child: IndexedStack(index: index, children: pages)),
      ])),
      bottomNavigationBar: wide ? null : NavigationBar(backgroundColor: const Color(0xFF0A1727), selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v), destinations: const [NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Home'), NavigationDestination(icon: Icon(Icons.confirmation_number_outlined), label: 'Tickets'), NavigationDestination(icon: Icon(Icons.people_outline), label: 'Leads'), NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Live Map')]),
      floatingActionButton: index == 1 ? FloatingActionButton.extended(onPressed: () => _openTicket(null), icon: const Icon(Icons.add), label: const Text('New Ticket'), backgroundColor: blue) : null,
    );
  }
  Future<void> _openTicket(Map<String,dynamic>? ticket) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ticket == null ? TicketFormPage(api: api) : TicketDetailPage(api: api, ticket: ticket)));
    if (changed == true) { refresh(); }
  }
  Future<void> _editLead(Map<String,dynamic>? lead) async {
    final changed = await showDialog<bool>(context: context, builder: (_) => LeadEditDialog(api: api, lead: lead));
    if(changed == true) setState(() {});
  }
  Future<void> _companySettings() async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CompanySettingsPage(api: api)));
    if(changed == true) refresh();
  }
}

class _DashboardPage extends StatelessWidget {
  const _DashboardPage({required this.api, required this.dash, required this.loading, required this.error, required this.onRefresh, required this.onTicket});
  final OwnerApi api; final Map<String,dynamic> dash; final bool loading; final String? error; final Future<void> Function() onRefresh; final void Function(Map<String,dynamic>) onTicket;
  @override Widget build(BuildContext context) {
    final leads = Map<String,dynamic>.from(dash['leads'] ?? {}); final tickets = Map<String,dynamic>.from(dash['tickets'] ?? {});
    return RefreshIndicator(onRefresh: onRefresh, child: ListView(padding: const EdgeInsets.fromLTRB(18,18,18,90), children: [
      Row(children: [const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CONTROL CENTRE', style: TextStyle(color:cyan,fontSize:11,letterSpacing:2,fontWeight:FontWeight.bold)), SizedBox(height:5), Text('Business at a glance', style: TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:silver))])), IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh,color:cyan))]),
      const SizedBox(height: 16),
      if(error != null) Glass(child: Text(error!, style: const TextStyle(color:Colors.redAccent))),
      if(loading) const LinearProgressIndicator(),
      Wrap(spacing:12, runSpacing:12, children: [
        _MetricCard(title:'Total Leads', value:'${leads['total'] ?? 0}', icon:Icons.people_outline, color:cyan),
        _MetricCard(title:'Active Tickets', value:'${(tickets['pending'] ?? 0) + (tickets['processing'] ?? 0)}', icon:Icons.confirmation_number_outlined, color:blue),
        _MetricCard(title:'Live Technicians', value:'${tickets['live_technicians'] ?? 0}', icon:Icons.my_location, color:green),
        _MetricCard(title:'Completed Jobs', value:'${tickets['complete'] ?? 0}', icon:Icons.task_alt, color:green),
      ]),
      const SizedBox(height:14),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('FINANCIAL SNAPSHOT', style: TextStyle(color:cyan,letterSpacing:1.4,fontWeight:FontWeight.bold,fontSize:11)), const SizedBox(height:12), _MoneyRow('Project value', leads['value']), _MoneyRow('Payments received', leads['received'], color:green), _MoneyRow('Outstanding balance', leads['outstanding'], color:const Color(0xFFFFC857))])),
      const SizedBox(height:14),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('TICKET STATUS', style: TextStyle(color:cyan,letterSpacing:1.4,fontWeight:FontWeight.bold,fontSize:11)), const SizedBox(height:12), Row(children: [Expanded(child:_StatusStat('Pending',tickets['pending'] ?? 0,cyan)), Expanded(child:_StatusStat('Processing',tickets['processing'] ?? 0,const Color(0xFFFFC857))), Expanded(child:_StatusStat('Complete',tickets['complete'] ?? 0,green))])])),
      const SizedBox(height:14),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('RECENT SERVICE TICKETS', style: TextStyle(color:cyan,letterSpacing:1.4,fontWeight:FontWeight.bold,fontSize:11)), const SizedBox(height:8), ...((dash['recent_tickets'] as List? ?? []).map((x) => _TicketTile(ticket: Map<String,dynamic>.from(x), onTap: () => onTicket(Map<String,dynamic>.from(x))))) ])),
    ]));
  }
}

class _MetricCard extends StatelessWidget { const _MetricCard({required this.title,required this.value,required this.icon,required this.color}); final String title,value; final IconData icon; final Color color; @override Widget build(BuildContext context) { final w=(MediaQuery.sizeOf(context).width-54)/2; return SizedBox(width: w.clamp(145, 300).toDouble(), child: Glass(child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:color,size:24),const SizedBox(height:13),Text(value,style:const TextStyle(fontSize:27,fontWeight:FontWeight.w900,color:silver)),const SizedBox(height:3),Text(title,style:const TextStyle(color:Colors.white60,fontSize:12))]))); } }
class _MoneyRow extends StatelessWidget { const _MoneyRow(this.title,this.value,{this.color=silver}); final String title; final dynamic value; final Color color; @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[Expanded(child:Text(title,style:const TextStyle(color:Colors.white60))),Text(money.format((value as num?)?.toDouble() ?? 0),style:TextStyle(color:color,fontWeight:FontWeight.bold))])); }
class _StatusStat extends StatelessWidget { const _StatusStat(this.title,this.count,this.color); final String title; final dynamic count; final Color color; @override Widget build(BuildContext context)=>Column(children:[Text('$count',style:TextStyle(color:color,fontSize:24,fontWeight:FontWeight.w900)),Text(title,style:const TextStyle(color:Colors.white60,fontSize:11))]); }

class _TicketListPage extends StatefulWidget { const _TicketListPage({required this.api,required this.onChanged,required this.onOpen}); final OwnerApi api; final VoidCallback onChanged; final void Function(Map<String,dynamic>) onOpen; @override State<_TicketListPage> createState()=>_TicketListPageState(); }
class _TicketListPageState extends State<_TicketListPage> {
  final search=TextEditingController(); String status=''; List<dynamic> rows=[]; bool loading=true; String? error;
  @override void initState(){super.initState(); _load();}
  @override void dispose(){search.dispose();super.dispose();}
  Future<void> _load() async {setState(()=>loading=true);try{final result=await widget.api.tickets(q:search.text.trim(),status:status);if(mounted)setState(()=>rows=result); }catch(e){error=e.toString();}if(mounted)setState(()=>loading=false);}
  @override Widget build(BuildContext context)=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(16,16,16,100),children:[
    Row(children:[const Expanded(child:Text('Service Tickets',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900))),Text('${rows.length} shown',style:const TextStyle(color:Colors.white54))]),const SizedBox(height:12),
    TextField(controller:search,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:'Search ticket, client or technician',suffixIcon:IconButton(onPressed:_load,icon:const Icon(Icons.arrow_forward))),onSubmitted:(_)=>_load()),const SizedBox(height:10),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:['','Pending','Processing','Complete'].map((s)=>Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:Text(s.isEmpty?'All':s),selected:status==s,onSelected:(_){setState(()=>status=s);_load();}))).toList())),
    if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(loading)const LinearProgressIndicator(),
    ...rows.map((x)=>Padding(padding:const EdgeInsets.only(top:10),child:_TicketTile(ticket:Map<String,dynamic>.from(x),onTap:()=>widget.onOpen(Map<String,dynamic>.from(x))))),
    if(!loading && rows.isEmpty) const Padding(padding:EdgeInsets.all(28),child:Text('No tickets found.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white54))),
  ]));
}

class _TicketTile extends StatelessWidget { const _TicketTile({required this.ticket,required this.onTap}); final Map<String,dynamic> ticket; final VoidCallback onTap; @override Widget build(BuildContext context){final status=ticket['status']?.toString()??'Pending';final c=status=='Complete'?green:status=='Processing'?const Color(0xFFFFC857):cyan;return InkWell(onTap:onTap,borderRadius:BorderRadius.circular(16),child:Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Colors.white.withOpacity(.035),borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white.withOpacity(.08))),child:Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:blue.withOpacity(.15),borderRadius:BorderRadius.circular(13)),child:const Icon(Icons.confirmation_number_outlined,color:cyan)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(ticket['ticket_no']??'Ticket',style:const TextStyle(color:cyan,fontSize:11,fontWeight:FontWeight.bold)),const SizedBox(height:3),Text(ticket['client_name']??'Client',style:const TextStyle(fontWeight:FontWeight.bold)),Text(ticket['subject']??'',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white60,fontSize:12))])),Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:c.withOpacity(.13),borderRadius:BorderRadius.circular(15)),child:Text(status,style:TextStyle(color:c,fontSize:10,fontWeight:FontWeight.bold))),const SizedBox(width:4),const Icon(Icons.chevron_right,color:Colors.white38)])));} }

class TicketFormPage extends StatefulWidget { const TicketFormPage({super.key,required this.api,this.ticket}); final OwnerApi api; final Map<String,dynamic>? ticket; @override State<TicketFormPage> createState()=>_TicketFormPageState(); }
class _TicketFormPageState extends State<TicketFormPage>{
  final form=GlobalKey<FormState>(); late final Map<String,TextEditingController> c={for(final k in ['client_name','client_company','client_phone','client_email','subject','service','description','service_address','technician_name','technician_phone']) k:TextEditingController(text:widget.ticket?[k]?.toString()??'')};
  String priority='Normal';String status='Pending';final reason=TextEditingController();bool busy=false;
  @override void initState(){super.initState();priority=widget.ticket?['priority']?.toString()??'Normal';status=widget.ticket?['status']?.toString()??'Pending';}
  @override void dispose(){for(final x in c.values)x.dispose();reason.dispose();super.dispose();}
  String? requiredValue(String? v)=>v==null||v.trim().isEmpty?'Required field':null;
  Widget field(String key,String label,{bool required=false,int lines=1,TextInputType? keyboard})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:c[key],validator:required?requiredValue:null,maxLines:lines,keyboardType:keyboard,decoration:InputDecoration(labelText:label)));
  Future<void> save() async {if(!form.currentState!.validate())return;setState(()=>busy=true);final data={for(final entry in c.entries)entry.key:entry.value.text.trim(),'priority':priority};if(widget.ticket!=null){data['status']=status;if(status!=widget.ticket!['status'])data['reason']=reason.text.trim();}try{await widget.api.saveTicket(data,id:widget.ticket?['id']?.toString());if(mounted)Navigator.pop(context,true);}catch(e){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>busy=false);}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.ticket==null?'Raise New Ticket':'Edit Ticket')),body:Form(key:form,child:ListView(padding:const EdgeInsets.all(16),children:[Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('CLIENT & REQUEST',style:TextStyle(color:cyan,fontWeight:FontWeight.bold,letterSpacing:1.2)),const SizedBox(height:14),field('client_name','Client name',required:true),field('client_company','Company / organisation'),field('client_phone','WhatsApp / phone',keyboard:TextInputType.phone),field('client_email','Email',keyboard:TextInputType.emailAddress),field('subject','Request title',required:true),field('service','Service category',required:true),field('description','Request details',lines:3),field('service_address','Service visit address',lines:2),DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'Priority'),items:['Low','Normal','High','Urgent'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>priority=v??priority)),const SizedBox(height:14),field('technician_name','Assigned technician'),field('technician_phone','Technician phone',keyboard:TextInputType.phone),if(widget.ticket!=null)...[DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'Work status'),items:['Pending','Processing','Complete'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>status=v??status)),if(status!=widget.ticket!['status'])Padding(padding:const EdgeInsets.only(top:12),child:TextFormField(controller:reason,validator:requiredValue,maxLines:2,decoration:const InputDecoration(labelText:'Reason for status change')))],const SizedBox(height:18),FilledButton.icon(onPressed:busy?null:save,icon:const Icon(Icons.save),label:Text(busy?'Saving...':'Save Ticket'),style:FilledButton.styleFrom(backgroundColor:blue,minimumSize:const Size.fromHeight(50)))]))])));
}

class TicketDetailPage extends StatefulWidget { const TicketDetailPage({super.key,required this.api,required this.ticket}); final OwnerApi api; final Map<String,dynamic> ticket; @override State<TicketDetailPage> createState()=>_TicketDetailPageState(); }
class _TicketDetailPageState extends State<TicketDetailPage>{late Map<String,dynamic> t=widget.ticket;Timer? timer;
 @override void initState(){super.initState();_refresh();timer=Timer.periodic(const Duration(seconds:8),(_)=>_refresh());}
 @override void dispose(){timer?.cancel();super.dispose();}
 Future<void> _refresh() async {try{final x=await widget.api.ticket(t['id'].toString());if(mounted)setState(()=>t=x);}catch(_){} }
 Future<void> _edit() async {final changed=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>TicketFormPage(api:widget.api,ticket:t)));if(changed==true){await _refresh();}}
 Future<void> _delete() async {final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete ticket?'),content:const Text('This will revoke technician and client QR links. This action cannot be undone.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));if(yes==true){try{await widget.api.deleteTicket(t['id'].toString());if(mounted)Navigator.pop(context,true);}catch(e){_toast(e.toString());}}}
 Future<void> _rotate() async {try{t=await widget.api.rotateQr(t['id'].toString());if(mounted)setState((){});_toast('Technician QR regenerated. Previous code is revoked.');}catch(e){_toast(e.toString());}}
 Future<void> _whatsapp() async {final phone=(t['client_phone']??'').toString().replaceAll(RegExp(r'\D'), '');final url=(t['client_tracking_url']??'').toString();final msg='Hello ${t['client_name']??'Client'}, your RR DigitalForge service ticket ${t['ticket_no']} is registered. Track progress: $url\nTechnician QR code: ${t['qr_url']}';final uri=Uri.parse('https://wa.me/${phone.length==10?'91$phone':phone}?text=${Uri.encodeComponent(msg)}');if(!await launchUrl(uri,mode:LaunchMode.externalApplication))_toast('Could not open WhatsApp.');}
 void _toast(String m)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(m)));
 Future<void> _maps() async {final loc=t['location'];if(loc is! Map||loc['latitude']==null)return;final uri=Uri.parse('https://www.google.com/maps/search/?api=1&query=${loc['latitude']},${loc['longitude']}');await launchUrl(uri,mode:LaunchMode.externalApplication);}
 @override Widget build(BuildContext context){final loc=t['location'];final links=Map<String,dynamic>.from(t);final hist=(t['status_history'] as List? ?? []);final status=t['status']??'Pending';final col=status=='Complete'?green:status=='Processing'?const Color(0xFFFFC857):cyan;return Scaffold(appBar:AppBar(title:Text(t['ticket_no']??'Ticket'),actions:[IconButton(onPressed:_edit,icon:const Icon(Icons.edit_outlined)),IconButton(onPressed:_delete,icon:const Icon(Icons.delete_outline,color:Colors.redAccent))]),body:ListView(padding:const EdgeInsets.all(16),children:[
 Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(t['subject']??'',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold))),_Pill(status,col)]),const SizedBox(height:10),_DetailLine('Client',t['client_name']),_DetailLine('Phone',t['client_phone']),_DetailLine('Service',t['service']),_DetailLine('Priority',t['priority']),_DetailLine('Technician',t['technician_name']),_DetailLine('Address',t['service_address']),_DetailLine('Reason',t['latest_reason'])])),
 const SizedBox(height:12),Glass(child:Column(children:[const Text('TECHNICIAN QR CODE',style:TextStyle(color:cyan,letterSpacing:1.4,fontWeight:FontWeight.bold)),const SizedBox(height:12),Container(color:Colors.white,padding:const EdgeInsets.all(10),child:QrImageView(data:(links['technician_url']??'').toString(),size:180)),const SizedBox(height:10),const Text('Scan with RR DigitalForge Technician App',style:TextStyle(color:Colors.white60,fontSize:12)),const SizedBox(height:10),OutlinedButton.icon(onPressed:_rotate,icon:const Icon(Icons.qr_code_2),label:const Text('Regenerate QR / Revoke old QR'))])),
 const SizedBox(height:12),Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('CLIENT & COMMUNICATION',style:TextStyle(color:cyan,letterSpacing:1.2,fontWeight:FontWeight.bold)),const SizedBox(height:10),SelectableText((links['client_tracking_url']??'').toString(),style:const TextStyle(fontSize:12,color:Colors.white70)),const SizedBox(height:10),FilledButton.icon(onPressed:_whatsapp,icon:const Icon(Icons.chat),label:const Text('Send WhatsApp update'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFF167C56),minimumSize:const Size.fromHeight(48)))])),
 const SizedBox(height:12),Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Text('TECHNICIAN LIVE LOCATION',style:TextStyle(color:cyan,letterSpacing:1.2,fontWeight:FontWeight.bold))),IconButton(onPressed:_refresh,icon:const Icon(Icons.refresh))]),if(loc is Map&&loc['latitude']!=null)...[_DetailLine('Latitude','${loc['latitude']}'),_DetailLine('Longitude','${loc['longitude']}'),_DetailLine('Accuracy','${loc['accuracy']??'-'} m'),FilledButton.icon(onPressed:_maps,icon:const Icon(Icons.map),label:const Text('Open in Google Maps'))]else const Text('No location has been shared yet.',style:TextStyle(color:Colors.white60)),Text('Tracking: ${t['tracking_active']==true?'Active':'Stopped'}',style:TextStyle(color:t['tracking_active']==true?green:Colors.white60))])),
 const SizedBox(height:12),Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('STATUS HISTORY',style:TextStyle(color:cyan,letterSpacing:1.2,fontWeight:FontWeight.bold)),const SizedBox(height:8),...hist.reversed.map((x){final h=Map<String,dynamic>.from(x);return ListTile(contentPadding:EdgeInsets.zero,dense:true,leading:const Icon(Icons.circle,size:10,color:blue),title:Text('${h['status']}  •  ${h['actor']??'Technician'}'),subtitle:Text('${h['reason']??''}\n${_date(h['at'])}'));})])),
 ]));}
}

class _LeadListPage extends StatefulWidget { const _LeadListPage({required this.api}); final OwnerApi api; @override State<_LeadListPage> createState()=>_LeadListPageState(); }
class _LeadListPageState extends State<_LeadListPage>{final search=TextEditingController();List<dynamic> rows=[];bool loading=true;String? error;@override void initState(){super.initState();_load();}@override void dispose(){search.dispose();super.dispose();}Future<void> _load()async{setState(()=>loading=true);try{rows=await widget.api.leads(q:search.text.trim());}catch(e){error=e.toString();}if(mounted)setState(()=>loading=false);}Future<void> _edit(Map<String,dynamic>? lead)async{final result=await showDialog<bool>(context:context,builder:(_)=>LeadEditDialog(api:widget.api,lead:lead));if(result==true)_load();}Future<void> _delete(Map<String,dynamic> lead)async{final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete lead?'),content:Text('Delete ${lead['lead_name']}?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));if(yes==true){try{await widget.api.deleteLead(lead['id'].toString());_load();}catch(e){_toast(e.toString());}}}void _toast(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
@override Widget build(BuildContext context)=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(16,16,16,100),children:[Row(children:[const Expanded(child:Text('Leads & Payments',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900))),TextButton.icon(onPressed:()=>_edit(null),icon:const Icon(Icons.add),label:const Text('New Lead'))]),const SizedBox(height:12),TextField(controller:search,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:'Search client or service',suffixIcon:IconButton(onPressed:_load,icon:const Icon(Icons.search))),onSubmitted:(_)=>_load()),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),if(loading)const LinearProgressIndicator(),...rows.map((x){final l=Map<String,dynamic>.from(x);final due=((l['amount'] as num?)?.toDouble()??0)-((l['paid_amount'] as num?)?.toDouble()??0);return Padding(padding:const EdgeInsets.only(top:10),child:Glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(l['lead_name']??'',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))),PopupMenuButton<String>(onSelected:(v){if(v=='edit')_edit(l);if(v=='delete')_delete(l);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))])]),Text(l['service']??'',style:const TextStyle(color:Colors.white60)),const SizedBox(height:10),Row(children:[Expanded(child:Text('Value ${money.format((l['amount'] as num?)?.toDouble()??0)}',style:const TextStyle(fontSize:12))),Text('Paid ${money.format((l['paid_amount'] as num?)?.toDouble()??0)}',style:const TextStyle(color:green,fontSize:12))]),const SizedBox(height:6),Row(children:[_Pill(l['work_status']??'Pending',_statusColor(l['work_status']??'Pending')),_Pill(due>0?'Due ${money.format(due)}':'Paid',due>0?const Color(0xFFFFC857):green)])])));})]));}

class LeadEditDialog extends StatefulWidget { const LeadEditDialog({super.key,required this.api,this.lead});final OwnerApi api;final Map<String,dynamic>? lead;@override State<LeadEditDialog> createState()=>_LeadEditDialogState(); }
class _LeadEditDialogState extends State<LeadEditDialog>{final formKey=GlobalKey<FormState>();late final fields={for(final k in ['lead_name','client_company','phone','email','service','description','source','amount','paid_amount','notes'])k:TextEditingController(text:widget.lead?[k]?.toString()??'')};String status='Pending',mode='';bool busy=false;@override void initState(){super.initState();status=widget.lead?['work_status']?.toString()??'Pending';mode=widget.lead?['payment_mode']?.toString()??'';}@override void dispose(){for(final x in fields.values)x.dispose();super.dispose();}String? req(String? v)=>v==null||v.trim().isEmpty?'Required':null;Widget f(String k,String label,{bool required=false,TextInputType? type,int lines=1})=>Padding(padding:const EdgeInsets.only(bottom:9),child:TextFormField(controller:fields[k],validator:required?req:null,keyboardType:type,maxLines:lines,decoration:InputDecoration(labelText:label)));Future<void> save()async{if(!(formKey.currentState?.validate()??false))return;setState(()=>busy=true);final data={for(final e in fields.entries)e.key:e.value.text.trim(),'work_status':status,'payment_mode':mode};try{await widget.api.saveLead(data,id:widget.lead?['id']?.toString());if(mounted)Navigator.pop(context,true);}catch(e){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>busy=false);}
@override Widget build(BuildContext context)=>AlertDialog(backgroundColor:const Color(0xFF132238),title:Text(widget.lead==null?'New Lead':'Edit Lead'),content:SizedBox(width:460,child:SingleChildScrollView(child:Form(key:formKey,child:Column(mainAxisSize:MainAxisSize.min,children:[f('lead_name','Client / lead name',required:true),f('client_company','Company'),f('phone','Phone',type:TextInputType.phone),f('email','Email',type:TextInputType.emailAddress),f('service','Service / project',required:true),f('description','Description',lines:2),f('source','Lead source'),f('amount','Project amount',type:const TextInputType.numberWithOptions(decimal:true)),f('paid_amount','Received amount',type:const TextInputType.numberWithOptions(decimal:true)),DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'Work status'),items:['Pending','Processing','Complete'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>status=v??status)),const SizedBox(height:10),DropdownButtonFormField<String>(value:mode,decoration:const InputDecoration(labelText:'Payment mode'),items:['','UPI','Cheque','Cash','Card'].map((s)=>DropdownMenuItem(value:s,child:Text(s.isEmpty?'Not set':s))).toList(),onChanged:(v)=>setState(()=>mode=v??'')),const SizedBox(height:10),f('notes','Internal notes',lines:2)])))),actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Cancel')),FilledButton(onPressed:busy?null:save,child:Text(busy?'Saving...':'Save'))]);}

class _LiveMapPage extends StatefulWidget {
  const _LiveMapPage({required this.api});

  final OwnerApi api;

  @override
  State<_LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<_LiveMapPage> {
  List<dynamic> live = [];
  bool loading = true;
  String? error;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _load(),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await widget.api.liveTechnicians();
      if (!mounted) return;
      setState(() {
        live = results;
        error = null;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = live.where((item) {
      return item['live'] == true &&
          item['latitude'] is num &&
          item['longitude'] is num;
    }).toList();

    final center = valid.isNotEmpty
        ? LatLng(
            (valid.first['latitude'] as num).toDouble(),
            (valid.first['longitude'] as num).toDouble(),
          )
        : const LatLng(19.0760, 72.8777);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Technician Live Map',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                '${valid.length} locations',
                style: const TextStyle(color: cyan),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh locations',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: valid.isEmpty ? 5.5 : 12,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.rrdigitalforge.rrdf_owner',
                  ),
                  MarkerLayer(
                    markers: valid.map((item) {
                      final point = LatLng(
                        (item['latitude'] as num).toDouble(),
                        (item['longitude'] as num).toDouble(),
                      );
                      return Marker(
                        point: point,
                        width: 44,
                        height: 52,
                        child: Tooltip(
                          message: '${item['technician_name']} • ${item['ticket_no']}',
                          child: const Icon(
                            Icons.location_on,
                            size: 42,
                            color: Color(0xFF12A5FF),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        '© OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 210,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            children: [
              if (error != null)
                Text(
                  error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              if (loading) const LinearProgressIndicator(),
              if (!loading && error == null && valid.isEmpty)
                const Glass(
                  child: Text(
                    'No technicians are currently sharing live GPS. '
                    'Location sharing requires the technician to consent '
                    'and start the foreground service.',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              ...valid.map((item) {
                final latitude = (item['latitude'] as num).toDouble();
                final longitude = (item['longitude'] as num).toDouble();
                final mapUrl = Uri.parse(
                  'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Glass(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_pin_circle,
                          color: cyan,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item['technician_name'] ?? 'Technician'} • ${item['ticket_no'] ?? ''}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${item['client_name'] ?? ''} • ${item['status'] ?? ''}',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                item['reason']?.toString() ?? '',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Open location in Google Maps',
                          onPressed: () => launchUrl(mapUrl),
                          icon: const Icon(Icons.directions, color: blue),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class CompanySettingsPage extends StatefulWidget {const CompanySettingsPage({super.key,required this.api});final OwnerApi api;@override State<CompanySettingsPage> createState()=>_CompanySettingsPageState();}
class _CompanySettingsPageState extends State<CompanySettingsPage>{final keys=['company_name','tagline','address','phone','email','website','gstin','footer_note'];late final c={for(final k in keys)k:TextEditingController()};bool loading=true;@override void initState(){super.initState();_load();}@override void dispose(){for(final x in c.values)x.dispose();super.dispose();}Future<void> _load()async{try{final data=await widget.api.company();for(final k in keys)c[k]!.text=data[k]?.toString()??'';}catch(e){_toast(e.toString());}if(mounted)setState(()=>loading=false);}Future<void> _save()async{try{await widget.api.saveCompany({for(final k in keys)k:c[k]!.text.trim()});if(mounted)Navigator.pop(context,true);}catch(e){_toast(e.toString());}}void _toast(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Company Profile')),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[Glass(child:Column(children:[for(final k in keys)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c[k],maxLines:k=='address'||k=='footer_note'?3:1,decoration:InputDecoration(labelText:k.replaceAll('_',' ').toUpperCase()))),FilledButton.icon(onPressed:_save,icon:const Icon(Icons.save),label:const Text('Save Company Details'),style:FilledButton.styleFrom(backgroundColor:blue,minimumSize:const Size.fromHeight(50)))]))]));}

class _Pill extends StatelessWidget {const _Pill(this.text,this.color);final String text;final Color color;@override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(right:6,top:4),padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:color.withOpacity(.14),borderRadius:BorderRadius.circular(20),border:Border.all(color:color.withOpacity(.45))),child:Text(text,style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.bold)));}
class _DetailLine extends StatelessWidget {const _DetailLine(this.label,this.value);final String label;final dynamic value;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:90,child:Text(label,style:const TextStyle(color:Colors.white54,fontSize:12))),Expanded(child:Text(value?.toString()??'-',style:const TextStyle(color:silver,fontSize:13,fontWeight:FontWeight.w600)))]));}
Color _statusColor(String s)=>s=='Complete'?green:s=='Processing'?const Color(0xFFFFC857):cyan;
String _date(dynamic s){if(s==null)return '';try{return DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(s.toString()).toLocal());}catch(_){return s.toString();}}
