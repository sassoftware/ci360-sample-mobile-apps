import React, {useState} from 'react';
import {ScrollView} from 'react-native';
import {CI360SDK} from '../sdk';
import {showToast} from '../toast';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, CardRow, FieldRow, ButtonRow, PrimaryButton} from '../style';

function jsonToStringMap(text: string): Record<string, unknown> | null {
  try {
    const parsed = JSON.parse(text.trim() || '{}');
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function EventsHubScreen({navigation}: any) {
  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="events" title="Events" />
        <Divider />
        <SectionLabel text="Events" />
        <CardGroup>
          <CardRow
            title="Custom Event"
            subtitle="Send a named app event with attributes"
            iconId="events"
            navigable
            onPress={() => navigation.navigate('CustomEvent')}
          />
          <CardRow
            title="newPage Event"
            subtitle="Track a page view by URI"
            iconId="events"
            navigable
            onPress={() => navigation.navigate('NewPageEvent')}
          />
          <CardRow
            title="Product View: Cart Event"
            subtitle="Send a product view or cart event"
            iconId="events"
            navigable
            onPress={() => navigation.navigate('ProductViewCartEvent')}
          />
        </CardGroup>
      </ScreenScroll>
    </ScrollView>
  );
}

export function CustomEventScreen() {
  const [name, setName] = useState('test');
  const [attributes, setAttributes] = useState('{}');

  const onSend = () => {
    const trimmed = name.trim();
    if (!trimmed) {
      showToast('Event name required');
      return;
    }
    const parsed = jsonToStringMap(attributes);
    if (parsed === null) {
      showToast('Invalid attributes JSON');
      return;
    }
    CI360SDK.addAppEvent(trimmed, parsed);
    showToast(`Sent event: ${trimmed}`);
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="events" title="Custom Event" />
        <Divider />
        <SectionLabel text="Custom Event" />
        <CardGroup>
          <FieldRow label="Event Name" value={name} onChangeText={setName} />
          <FieldRow label="Attributes (JSON)" value={attributes} onChangeText={setAttributes} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Send Event" onPress={onSend} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}

export function NewPageEventScreen() {
  const [uri, setUri] = useState('/');

  const onSend = () => {
    const trimmed = uri.trim() || '/';
    CI360SDK.newPage(trimmed);
    showToast(`Tracked page: ${trimmed}`);
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="events" title="newPage Event" />
        <Divider />
        <SectionLabel text="newPage Event" />
        <CardGroup>
          <FieldRow label="URI" value={uri} onChangeText={setUri} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Track Page" onPress={onSend} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}

export function ProductViewCartEventScreen() {
  const [productViewName, setProductViewName] = useState('product_view');
  const [productAttributes, setProductAttributes] = useState('{}');
  const [cartEventName, setCartEventName] = useState('product_view');
  const [cartItem, setCartItem] = useState(
    '{"productId":"probe-001","productName":"Probe","unitPrice":"10.00","quantity":"1"}',
  );

  const onSendProductView = () => {
    const trimmed = productViewName.trim();
    if (!trimmed) {
      showToast('Event name required');
      return;
    }
    const parsed = jsonToStringMap(productAttributes);
    if (parsed === null) {
      showToast('Invalid attributes JSON');
      return;
    }
    CI360SDK.addAppEvent(trimmed, parsed);
    showToast(`Sent product view event: ${trimmed}`);
  };

  const onSendCartEvent = () => {
    const trimmed = cartEventName.trim();
    if (!trimmed) {
      showToast('Event name required');
      return;
    }
    const parsed = jsonToStringMap(cartItem);
    if (parsed === null || Object.keys(parsed).length === 0) {
      showToast('Cart item must contain at least one field');
      return;
    }
    // NOTE: the vendored native bridge doesn't expose a dedicated cart-event API (Flutter's
    // addCartEvent), only the generic addAppEvent -- disclosed, not silently substituted.
    CI360SDK.addAppEvent(trimmed, parsed);
    showToast(`Sent cart event: ${trimmed}`);
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="events" title="Product View: Cart Event" />
        <Divider />
        <SectionLabel text="Product View" />
        <CardGroup>
          <FieldRow label="Event Name" value={productViewName} onChangeText={setProductViewName} />
          <FieldRow label="Product Attributes (JSON)" value={productAttributes} onChangeText={setProductAttributes} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Send Product View Event" onPress={onSendProductView} />
        </ButtonRow>
        <Divider />
        <SectionLabel text="Cart Item" />
        <CardGroup>
          <FieldRow label="Event Name" value={cartEventName} onChangeText={setCartEventName} />
          <FieldRow label="Cart Item (JSON)" value={cartItem} onChangeText={setCartItem} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Send Cart Event" onPress={onSendCartEvent} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}
