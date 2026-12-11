/**
 * CharDetailLevelAndFetterRow — 等级和好感行
 *
 * 用于角色详情英雄区的等级和好感度显示，支持 Portrait 和 Landscape 两种模式。
 */
import { themeManager, ThemeManager, getGenshinElementColor, HeroPanelMode, TransparentColorCache } from 'basic';
import { GenshinCharacterDetailViewModel } from '../../viewmodel/GenshinCharacterDetailViewModel';

@ComponentV2
export struct CharDetailLevelAndFetterRow {
  @Param vm: GenshinCharacterDetailViewModel = new GenshinCharacterDetailViewModel();
  @Param mode: HeroPanelMode = HeroPanelMode.PORTRAIT;
  @Local private tm: ThemeManager = themeManager;

  /** 元素标签背景色：由 color.json 的元素色 + 15% 透明度生成（随深浅色模式重算） */
  private getElementBgColor(): string {
    return TransparentColorCache.elementBackground(this.vm.charElement);
  }

  build() {
    Row({ space: this.mode === HeroPanelMode.PORTRAIT ? this.tm.current.value8 : this.tm.current.value4 }) {
      Text(`Lv.${this.vm.charLevel}`)
        .fontSize(this.mode === HeroPanelMode.PORTRAIT ? this.tm.current.font13 : this.tm.current.font11)
        .fontColor(this.tm.current.textOnDarkMedium)

      Text($r('app.string.character_fetter_value', this.vm.charFetter))
        .fontSize(this.mode === HeroPanelMode.PORTRAIT ? this.tm.current.font11 : this.tm.current.font11)
        .fontColor(getGenshinElementColor(this.vm.charElement))
        .backgroundColor(this.getElementBgColor())
        .border({ width: this.tm.current.value1, color: TransparentColorCache.whiteWith60 })
        .borderRadius(this.tm.current.value4)
        .padding({
          left: this.tm.current.value4,
          right: this.tm.current.value4,
          top: this.tm.current.value1,
          bottom: this.tm.current.value1
        })
    }
  }
}
