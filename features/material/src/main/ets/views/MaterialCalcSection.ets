/**
 * MaterialCalcSection.ets — 材料 Section 组件
 *
 * 显示角色材料或武器材料的 Section。
 */

import { themeManager, ThemeManager } from 'basic';
import { MaterialCalcSectionVM, MaterialCalcItemVM } from '../model/MaterialCalcModels';
import { MaterialCalcItem } from './MaterialCalcItem';

@ComponentV2
export struct MaterialCalcSection {
  @Param section: MaterialCalcSectionVM = new MaterialCalcSectionVM();
  @Param iconName: string = '👤';

  @Local private tm: ThemeManager = themeManager;

  build() {
    Column({ space: 10 }) {
      // Section 标题行
      Row({ space: 8 }) {
        // 图标
        Text(this.iconName)
          .fontSize(16)

        // 标题
        Text(this.section.title)
          .fontSize(this.tm.current.fontBold16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.tm.current.colorTextPrimary)

        // 进度
        Text(`${this.section.progressPercent}%`)
          .fontSize(this.tm.current.font12)
          .fontColor(this.tm.current.colorTextSecondary)
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)

      // 缺少数量提示
      if (this.section.hasData) {
        Text(this.section.deficitCount > 0
          ? $r('app.string.material_calc_deficit', this.section.deficitCount)
          : $r('app.string.material_calc_sufficient'))
          .fontSize(this.tm.current.font12)
          .fontColor(this.section.deficitCount > 0 ? this.tm.current.colorDanger : this.tm.current.colorPrimary)
          .width('100%')
      }

      // 材料列表
      if (this.section.hasData) {
        Column({ space: 6 }) {
          ForEach(this.section.items, (item: MaterialCalcItemVM) => {
            MaterialCalcItem({ item: item })
          }, (item: MaterialCalcItemVM) => item.materialId)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.tm.current.colorSurfaceCard)
    .borderRadius(this.tm.current.radius12)
    .border({ width: 1, color: this.tm.current.colorDivider })
  }
}

@Preview
@ComponentV2
export struct MaterialCalcSectionPreview {
  @Local section: MaterialCalcSectionVM = new MaterialCalcSectionVM();

  aboutToAppear(): void {
    this.section.title = $r('app.string.material_section_avatar');
    this.section.progressPercent = 35;
    this.section.deficitCount = 82;
    this.section.hasData = true;
    this.section.items = [
      { materialId: '1', name: '哀叙冰玉', rarity: 5, have: 12, need: 46 } as MaterialCalcItemVM,
      { materialId: '2', name: '极寒之核', rarity: 4, have: 8, need: 46 } as MaterialCalcItemVM,
    ];
  }

  build() {
    Column() {
      MaterialCalcSection({
        section: this.section,
        iconName: '👤'
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#1a1a2e')
  }
}
