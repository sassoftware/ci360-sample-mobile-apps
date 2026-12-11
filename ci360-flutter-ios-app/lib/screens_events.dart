import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';

class EventsHubScreen extends StatelessWidget {
  const EventsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'events', title: 'Events'),
      Style.divider,
      Style.sectionLabel('Events'),
      Style.cardGroup([
        Style.cardRow(
          title: 'Custom Event',
          subtitle: 'Send a named app event with attributes',
          navigable: true,
          iconId: 'events',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomEventScreen())),
        ),
        Style.cardRow(
          title: 'newPage Event',
          subtitle: 'Track a page view by URI',
          navigable: true,
          iconId: 'events',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPageEventScreen())),
        ),
        Style.cardRow(
          title: 'Product View: Cart Event',
          subtitle: 'Send a product view or cart event',
          navigable: true,
          iconId: 'events',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductViewCartEventScreen())),
        ),
      ]),
    ]));
  }
}

class CustomEventScreen extends StatefulWidget {
  const CustomEventScreen({super.key});
  @override
  State<CustomEventScreen> createState() => _CustomEventScreenState();
}

class _CustomEventScreenState extends State<CustomEventScreen> {
  final nameController = TextEditingController(text: 'test');
  final attributesController = TextEditingController(text: '{}');

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'events', title: 'Custom Event'),
      Style.divider,
      Style.sectionLabel('Custom Event'),
      Style.cardGroup([
        Style.fieldRow(label: 'Event Name', controller: nameController),
        Style.fieldRow(label: 'Attributes (JSON)', controller: attributesController),
      ]),
      Style.buttonRow([
        Style.primaryButton('Send Event', () async {
          final name = nameController.text.trim();
          if (name.isEmpty) {
            state.toast('Event name required');
            state.log('Events', 'Event name required', DebugLevel.error);
            return;
          }
          final attributes = jsonToStringMap(attributesController.text);
          if (attributes == null) {
            state.toast('Invalid attributes JSON');
            state.log('Events', 'Invalid attributes JSON', DebugLevel.error);
            return;
          }
          await CI360SDK.addAppEvent(name, attributes);
          state.toast('Sent event: $name');
          state.log('Events', 'Sent event: $name', DebugLevel.success);
        }),
      ]),
    ]));
  }
}

class NewPageEventScreen extends StatefulWidget {
  const NewPageEventScreen({super.key});
  @override
  State<NewPageEventScreen> createState() => _NewPageEventScreenState();
}

class _NewPageEventScreenState extends State<NewPageEventScreen> {
  final uriController = TextEditingController(text: '/');

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'events', title: 'newPage Event'),
      Style.divider,
      Style.sectionLabel('newPage Event'),
      Style.cardGroup([Style.fieldRow(label: 'URI', controller: uriController)]),
      Style.buttonRow([
        Style.primaryButton('Track Page', () async {
          final uri = uriController.text.trim().isEmpty ? '/' : uriController.text.trim();
          await CI360SDK.newPage(uri);
          state.toast('Tracked page: $uri');
          state.log('Events', 'Tracked page: $uri', DebugLevel.success);
        }),
      ]),
    ]));
  }
}

class ProductViewCartEventScreen extends StatefulWidget {
  const ProductViewCartEventScreen({super.key});
  @override
  State<ProductViewCartEventScreen> createState() => _ProductViewCartEventScreenState();
}

class _ProductViewCartEventScreenState extends State<ProductViewCartEventScreen> {
  final productViewName = TextEditingController(text: 'product_view');
  final productAttributes = TextEditingController(text: '{}');
  final cartEventName = TextEditingController(text: 'product_view');
  final cartItem = TextEditingController(
      text: '{"productId":"probe-001","productName":"Probe","unitPrice":"10.00","quantity":"1"}');

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'events', title: 'Product View: Cart Event'),
      Style.divider,
      Style.sectionLabel('Product View'),
      Style.cardGroup([
        Style.fieldRow(label: 'Event Name', controller: productViewName),
        Style.fieldRow(label: 'Product Attributes (JSON)', controller: productAttributes),
      ]),
      Style.buttonRow([
        Style.primaryButton('Send Product View Event', () async {
          final name = productViewName.text.trim();
          if (name.isEmpty) {
            state.toast('Event name required');
            state.log('Product View', 'Event name required', DebugLevel.error);
            return;
          }
          final attributes = jsonToStringMap(productAttributes.text);
          if (attributes == null) {
            state.toast('Invalid attributes JSON');
            state.log('Product View', 'Invalid attributes JSON', DebugLevel.error);
            return;
          }
          await CI360SDK.addAppEvent(name, attributes);
          state.toast('Sent product view event: $name');
          state.log('Product View', 'Sent product view event: $name', DebugLevel.success);
        }),
      ]),
      Style.divider,
      Style.sectionLabel('Cart Item'),
      Style.cardGroup([
        Style.fieldRow(label: 'Event Name', controller: cartEventName),
        Style.fieldRow(label: 'Cart Item (JSON)', controller: cartItem),
      ]),
      Style.buttonRow([
        Style.primaryButton('Send Cart Event', () async {
          final name = cartEventName.text.trim();
          if (name.isEmpty) {
            state.toast('Event name required');
            state.log('Cart Event', 'Event name required', DebugLevel.error);
            return;
          }
          final item = jsonToStringMap(cartItem.text);
          if (item == null || item.isEmpty) {
            state.toast('Cart item must contain at least one field');
            state.log('Cart Event', 'Cart item must contain at least one field', DebugLevel.error);
            return;
          }
          await CI360SDK.addCartEvent(name, const {}, item);
          state.toast('Sent cart event: $name');
          state.log('Cart Event', 'Sent cart event: $name', DebugLevel.success);
        }),
      ]),
    ]));
  }
}
