import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { PreferencesUtil } from '../common/PreferencesUtil';
import { MallStore } from '../viewmodel/MallStore';

const DOMAIN = 0x0001;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch (err) {
      hilog.error(DOMAIN, 'StarMall', 'Failed to set colorMode: %{public}s', JSON.stringify(err));
    }
    PreferencesUtil.init(this.context);
    MallStore.getInstance().initContext(this.context);
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'StarMall', 'Failed to load content: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'StarMall', 'Succeeded in loading Index.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'StarMall', 'EntryAbility onBackground');
  }
}
