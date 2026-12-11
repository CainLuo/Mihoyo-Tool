/**
 * MainTabMenuState — MainPage 标题栏状态
 *
 * 每个 Tab 一个 @ObservedV2 实例，替代 MainPage 里成组散落的 @Local 字段。
 * 字段变化由 @Trace 感知，MainPage 的菜单 getter 读取后自动刷新。
 */
import { AccountOption } from 'basic'

/** HomePage 标题栏状态：刷新按钮 */
@ObservedV2
export class HomeTabMenuState {
  /** 是否显示刷新按钮 */
  @Trace shouldShowRefresh: boolean = false
  /** 是否正在刷新（刷新中按钮禁用） */
  @Trace isRefreshing: boolean = false
  /** 刷新动作，由 HomePage 在 onReady 时注入 */
  doRefresh: () => void = () => {}
}

/** CharactersPage 标题栏状态：账号切换 + 刷新 */
@ObservedV2
export class CharactersTabMenuState {
  /** 是否显示账号切换按钮（多账号时） */
  @Trace shouldShowSwitcher: boolean = false
  /** 是否显示刷新按钮 */
  @Trace shouldShowRefresh: boolean = false
  /** 是否正在刷新（刷新中按钮禁用） */
  @Trace isRefreshing: boolean = false
  /** 账号切换弹窗的选项 */
  @Trace accountOptions: AccountOption[] = []
  /** 账号切换弹窗当前选中项 */
  @Trace selectedIdx: number = 0
  /** 刷新动作，由 CharactersPage 在 onReady 时注入 */
  doRefresh: () => void = () => {}
  /** 切换账号动作，由 CharactersPage 在 onReady 时注入 */
  doSelectAccount: (idx: number) => void = (_idx: number) => {}
}
