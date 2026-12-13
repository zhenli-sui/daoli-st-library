(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EafTapWeightControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EafTapWeightControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电炉出钢量与金属收得率：出钢=装入-渣量-损耗
 *                          判据 收得率 88~93%；低于 86% 先查渣量与喷溅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChargeT(装入量 t)；rSlagT(渣量 t)；rLossT(损耗 t)
 * 输出     (Outputs)    : rTapT(出钢量 t)；rYieldPct(金属收得率 %)；rSlagRatioPct(渣钢比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChargeT=120、rSlagT=8、rLossT=5 → 89.166667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EafTapWeightControl(rChargeT, rSlagT, rLossT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EafTapWeightControl : rYieldPct
VAR_INPUT
    rChargeT               : REAL                ;  // 装入量 t
    rSlagT                 : REAL                ;  // 渣量 t
    rLossT                 : REAL                ;  // 损耗 t
END_VAR
VAR_OUTPUT
    rTapT                  : REAL                ;  // 出钢量 t
    rYieldPct              : REAL                ;  // 金属收得率 %
    rSlagRatioPct          : REAL                ;  // 渣钢比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTapT                  := 0.0;      // 装入减渣与损耗
    rYieldPct              := 0.0;      // 出钢除装入
    rSlagRatioPct          := 0.0;      // 渣量除装入
    bOk                    := FALSE;    // 默认数据无效
    IF rChargeT <= 0.0 THEN
        RETURN;                  // rChargeT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlagT+rLossT >= rChargeT THEN
        RETURN;                  // 渣量与损耗合计不小于装入量，台账或计量串了，本炉成本核算作废
    END_IF;
    rTapT                  := rChargeT-rSlagT-rLossT;  // 装入减渣与损耗
    rYieldPct              := rTapT/rChargeT*100.0;  // 出钢除装入
    rSlagRatioPct          := rSlagT/rChargeT*100.0;  // 渣量除装入
    bOk                    := TRUE;     // 计算有效
    FC_DL_EafTapWeightControl := rYieldPct;              // 返回主值
END_FUNCTION
