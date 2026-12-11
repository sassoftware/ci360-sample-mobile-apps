import {Platform, ToastAndroid} from 'react-native';
import {showOverlayToast} from './toastState';

// Android matches the Kotlin app's own android.widget.Toast. iOS has no such non-blocking system
// toast, and Alert.alert is a full modal (wrong -- the Swift app uses a transient bubble overlay,
// not a system alert), so iOS renders its own bubble via ToastOverlay instead.
export function showToast(message: string): void {
  if (Platform.OS === 'android') {
    ToastAndroid.show(message, ToastAndroid.SHORT);
  } else {
    showOverlayToast(message);
  }
}
