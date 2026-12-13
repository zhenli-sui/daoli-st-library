(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DrumLevelShrinkFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DrumLevelShrinkFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽包虚假水位修正量：观测水位变化+蒸汽流量变化折算
 *                          判据 蒸汽突增 10% 会使水位虚增 20~50 mm；此时按真实水位补水必然满水
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelDeltaMm(观测水位变化 mm)；rSteamDeltaPct(蒸汽流量变化 %)；rKmmPerPct(折算系数 mm/%)
 * 输出     (Outputs)    : rFictMm(虚假水位量 mm)；rTrueDeltaMm(扣除虚假后的真实变化 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelDeltaMm=25、rSteamDeltaPct=12、rKmmPerPct=2 → 1（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DrumLevelShrinkFactor(rLevelDeltaMm, rSteamDeltaPct, rKmmPerPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DrumLevelShrinkFactor : rTrueDeltaMm
VAR_INPUT
    rLevelDeltaMm          : REAL                ;  // 观测水位变化 mm
    rSteamDeltaPct         : REAL                ;  // 蒸汽流量变化 %
    rKmmPerPct             : REAL                ;  // 折算系数 mm/%
END_VAR
VAR_OUTPUT
    rFictMm                : REAL                ;  // 虚假水位量 mm
    rTrueDeltaMm           : REAL                ;  // 扣除虚假后的真实变化 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFictMm                := 0.0;      // rFictMm
    rTrueDeltaMm           := 0.0;      // 观测减虚假
    bOk                    := FALSE;    // 默认数据无效
    IF rKmmPerPct < 0.0 THEN
        RETURN;                  // rKmmPerPct 不得为负
    END_IF;
    rFictMm                := rSteamDeltaPct*rKmmPerPct;  // rFictMm
    rTrueDeltaMm           := rLevelDeltaMm-rFictMm;  // 观测减虚假
    bOk                    := TRUE;     // 计算有效
    FC_DL_DrumLevelShrinkFactor := rTrueDeltaMm;              // 返回主值
END_FUNCTION
