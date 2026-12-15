/**
 * CharactersContent — 角色页内容区组件
 *
 * 根据 viewState 展示骨架屏、空态占位或角色网格。
 * 不含任何业务判断，所有状态由 CharactersViewModel 驱动。
 */
import { ThemeManager, themeManager, PlaceholderView, PlaceholderState, SegmentedTabBar, SegmentedTabItem, ViewState, AppRoutes } from 'basic';
import { CharactersViewModel } from '../viewmodel/CharactersViewModel';
import { GameDataSummary, GameId } from 'core';
import { CharacterCard } from './CharacterCard';
import { CharactersSkeleton } from './CharactersSkeleton';

@ComponentV2
export struct CharactersContent {
  @Param vm: CharactersViewModel = new CharactersViewModel();
  @Param scroller: Scroller = new Scroller();
  @Param onCardTap: (character: GameDataSummary) => void = (_c: GameDataSummary) => {};
  @Param detailStack: NavPathStack = new NavPathStack();
  @Param isSplit: boolean = false;
  @Local private tm: ThemeManager = themeManager;

  build() {
    Column() {
      // 多游戏时显示 Tab 栏
      if (this.vm.gameTabItems.length > 1) {
        SegmentedTabBar({
          tabs: this.vm.gameTabItems,
          selectedIdx: this.vm.selectedGameIdx,
          onSelect: (idx: number) => { this.vm.selectGame(idx) }
        })
        Divider().color(this.tm.current.colorDivider)
      }

      if (this.vm.viewState === ViewState.LOADING) {
        Scroll() {
          Column({ space: this.tm.current.font16 }) {
            CharactersSkeleton()
          }
          .width(this.tm.current.full)
          .padding({ top: this.tm.current.font16 })
        }
        .scrollBar(BarState.Off)
        .width(this.tm.current.full)
        .height(this.tm.current.full)
        .align(Alignment.Top)
        .layoutWeight(1)
      } else if (this.vm.viewState === ViewState.ERROR) {
        PlaceholderView({
          state: {
            icon: '⚠️',
            title: $r('app.string.common_load_failed_title'),
            description: $r('app.string.common_load_failed_desc'),
            buttonText: $r('app.string.common_load_failed_retry'),
            isButtonEnabled: true,
            onButtonTap: () => {
              this.vm.loadData().catch((_: Error | object) => {});
            }
          } as PlaceholderState
        })
      } else if (this.vm.viewState === ViewState.EMPTY) {
        // 无账号：显示登录占位；有账号但无数据：显示刷新提示
        if (this.vm.accountOptions.length === 0) {
          PlaceholderView({
            state: {
              icon: '📋',
              title: $r('app.string.home_placeholder_title'),
              description: $r('app.string.home_placeholder_desc'),
              buttonText: $r('app.string.home_placeholder_button'),
              isButtonEnabled: true,
              onButtonTap: () => {
                if (this.isSplit) {
                  this.detailStack.replacePath({ name: AppRoutes.LOGIN, param: null })
                } else {
                  this.detailStack.pushPathByName(AppRoutes.LOGIN, null)
                }
              }
            } as PlaceholderState
          })
        } else {
          PlaceholderView({
            state: {
              icon: '📋',
              title: $r('app.string.characters_placeholder_title'),
              description: $r('app.string.characters_placeholder_desc'),
              buttonText: $r('app.string.characters_no_data_hint'),
              onButtonTap: () => { this.vm.refresh() },
              // 同步进行中禁用，防止连续点击触发多轮同步
              isButtonEnabled: !this.vm.isRefreshing
            } as PlaceholderState
          })
        }
      } else {
        // DATA 状态：LazyForEach + Grid 懒加载
        Grid(this.scroller) {
          LazyForEach(this.vm.dataSource, (character: GameDataSummary) => {
            GridItem() {
              CharacterCard({
                character: character,
                gameId: this.vm.currentGameId,
                roleUid: '',
                onTap: (c: GameDataSummary) => { this.onCardTap(c) }
              })
            }
          }, (character: GameDataSummary) => `${character.gameId}_${character.entityId}`)
        }
        // 绝区零一行 3 个（卡片内容较少），原神 / 星铁保持一行 2 个
        .columnsTemplate(this.vm.currentGameId === GameId.ZZZ ? '1fr 1fr 1fr' : '1fr 1fr')
        // 预加载屏幕外的卡片，减少快速滚动时的白块（一屏约 6 张，再缓存一屏）
        .cachedCount(8)
        .columnsGap(this.tm.current.value12)
        .rowsGap(this.tm.current.value12)
        .padding({
          top: this.tm.current.value8,
          left: this.tm.current.font16,
          right: this.tm.current.font16,
          bottom: this.tm.current.value40
        })
        .edgeEffect(EdgeEffect.Spring)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
    }
    .width(this.tm.current.full)
    .height(this.tm.current.full)
  }
}

// ─── Preview ─────────────────────────────────────────────────────

@Preview
@ComponentV2
export struct CharactersContentPreviewEmpty {
  build() {
    CharactersContent({
      vm: new CharactersViewModel()
    })
    .height(600)
    .backgroundColor(themeManager.current.colorPageBg)
  }
}
