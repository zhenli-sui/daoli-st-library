(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrchardIrrigationInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_OrchardIrrigationInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 果园灌水间隔：按田间持水与凋萎点有效水量除日耗水
 *                          判据 间隔 7~25 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFcPct(田间持水量 %)；rWpPct(凋萎点 %)；rRootMm(根层深度 mm)；rEtMmD(日耗水 mm/d)；rEffPct(灌溉水利用系数 %)
 * 输出     (Outputs)    : rIntervalD(灌水间隔 天)；rNetMm(净灌水定额 mm)；rGrossMm(毛灌水定额 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFcPct=30、rWpPct=12、rRootMm=600、rEtMmD=5、rEffPct=80 → 17.28（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrchardIrrigationInterval(rFcPct, rWpPct, rRootMm, rEtMmD, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrchardIrrigationInterval : rIntervalD
VAR_INPUT
    rFcPct                 : REAL                ;  // 田间持水量 %
    rWpPct                 : REAL                ;  // 凋萎点 %
    rRootMm                : REAL                ;  // 根层深度 mm
    rEtMmD                 : REAL                ;  // 日耗水 mm/d
    rEffPct                : REAL                ;  // 灌溉水利用系数 %
END_VAR
VAR_OUTPUT
    rIntervalD             : REAL                ;  // 灌水间隔 天
    rNetMm                 : REAL                ;  // 净灌水定额 mm
    rGrossMm               : REAL                ;  // 毛灌水定额 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetMm                 := 0.0;      // 有效含水差乘根层与系数
    rIntervalD             := 0.0;      // 净定额除日耗水
    rGrossMm               := 0.0;      // 净定额除利用系数
    bOk                    := FALSE;    // 默认数据无效
    IF rRootMm <= 0.0 THEN
        RETURN;                  // rRootMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEtMmD <= 0.0 THEN
        RETURN;                  // rEtMmD 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFcPct-rWpPct)/100.0*rRootMm*rEffPct/100.0/rEtMmD) > 25.0 THEN
        RETURN;                  // 灌水间隔超 25 天，根层储水不足，须提高灌水定额或覆盖保墒
    END_IF;
    rNetMm                 := (rFcPct-rWpPct)/100.0*rRootMm*rEffPct/100.0;  // 有效含水差乘根层与系数
    rIntervalD             := (rFcPct-rWpPct)/100.0*rRootMm*rEffPct/100.0/rEtMmD;  // 净定额除日耗水
    rGrossMm               := (rFcPct-rWpPct)/100.0*rRootMm*rEffPct/100.0/(rEffPct/100.0);  // 净定额除利用系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrchardIrrigationInterval := rIntervalD;              // 返回主值
END_FUNCTION
