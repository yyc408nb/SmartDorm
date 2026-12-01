import { BORDER, MUTED, SURFACE_2, TEXT } from '../common/Theme';

@Component
export struct Pill {
  @Prop text: string = '';
  @Prop color: string = MUTED;
  @Prop bg: string = SURFACE_2;
  @Prop bordered: boolean = false;

  build() {
    Text(this.text)
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.color)
      .padding({ left: 9, right: 9, top: 4, bottom: 4 })
      .backgroundColor(this.bg)
      .borderRadius(20)
      .border({ width: this.bordered ? 1 : 0, color: BORDER })
  }
}

@Component
export struct SectionHeader {
  @Prop title: string = '';
  @Prop caption: string = '';
  @Prop action: string = '';
  onAction: () => void = () => {};

  build() {
    Row() {
      Column({ space: 3 }) {
        Text(this.title)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT)
        if (this.caption.length > 0) {
          Text(this.caption)
            .fontSize(11)
            .fontColor(MUTED)
        }
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      if (this.action.length > 0) {
        Text(this.action)
          .fontSize(12)
          .fontColor('#D8F26A')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor('#23281A')
          .borderRadius(14)
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

@Component
export struct EmptyState {
  @Prop glyph: string = '○';
  @Prop title: string = '暂无内容';
  @Prop detail: string = '';

  build() {
    Column({ space: 8 }) {
      Text(this.glyph)
        .fontSize(30)
        .fontColor('#4B505A')
      Text(this.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#B9BDC5')
      if (this.detail.length > 0) {
        Text(this.detail)
          .fontSize(12)
          .fontColor('#777C86')
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .padding({ top: 36, bottom: 36 })
    .alignItems(HorizontalAlign.Center)
  }
}
