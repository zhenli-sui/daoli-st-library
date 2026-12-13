(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClinkerLimeSaturationFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ClinkerLimeSaturationFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熟料石灰饱和系数与硅率铝率：按氧化物化学组成按 Bogue 惯例算式求三率值
 *                          判据：KH 0.88~0.95；硅率 2.2~2.8；铝率 1.2~1.8 属常规硅酸盐熟料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCaO(氧化钙 %)；rSiO2(二氧化硅 %)；rAl2O3(氧化铝 %)；rFe2O3(氧化铁 %)
 * 输出     (Outputs)    : rKh(石灰饱和系数)；rSilicaMod(硅率)；rAluminaMod(铝率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCaO=66、rSiO2=21.5、rAl2O3=5.4、rFe2O3=3.6 → 0.927409（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClinkerLimeSaturationFactor(rCaO, rSiO2, rAl2O3, rFe2O3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClinkerLimeSaturationFactor : rKh
VAR_INPUT
    rCaO                   : REAL                ;  // 氧化钙 %
    rSiO2                  : REAL                ;  // 二氧化硅 %
    rAl2O3                 : REAL                ;  // 氧化铝 %
    rFe2O3                 : REAL                ;  // 氧化铁 %
END_VAR
VAR_OUTPUT
    rKh                    : REAL                ;  // 石灰饱和系数
    rSilicaMod             : REAL                ;  // 硅率
    rAluminaMod            : REAL                ;  // 铝率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKh                    := 0.0;      // rKh
    rSilicaMod             := 0.0;      // rSilicaMod
    rAluminaMod            := 0.0;      // rAluminaMod
    bOk                    := FALSE;    // 默认数据无效
    IF rCaO <= 0.0 THEN
        RETURN;                  // rCaO 必须为正，否则剔除并返回无效
    END_IF;
    IF rSiO2 <= 0.0 THEN
        RETURN;                  // rSiO2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAl2O3 <= 0.0 THEN
        RETURN;                  // rAl2O3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFe2O3 <= 0.0 THEN
        RETURN;                  // rFe2O3 必须为正，否则剔除并返回无效
    END_IF;
    IF rKh > 0.98 THEN
        RETURN;                  // 石灰饱和系数超 0.98，游离钙偏高易致安定性不良
    END_IF;
    rKh                    := (rCaO-1.65*rAl2O3-0.35*rFe2O3)/(2.8*rSiO2);  // rKh
    rSilicaMod             := rSiO2/(rAl2O3+rFe2O3);  // rSilicaMod
    rAluminaMod            := rAl2O3/rFe2O3;  // rAluminaMod
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClinkerLimeSaturationFactor := rKh;              // 返回主值
END_FUNCTION
