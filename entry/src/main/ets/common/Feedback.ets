import { promptAction } from '@kit.ArkUI';

export function toast(message: string): void {
  if (message.length === 0) {
    return;
  }
  promptAction.showToast({
    message: message,
    duration: 1800,
    bottom: '80vp'
  });
}
