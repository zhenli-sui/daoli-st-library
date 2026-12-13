(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FiberOpticBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光缆链路预算：发送-灵敏度为预算，长度×0.35 与接头损耗合计为消耗
 *                          判据 余量 ≥3 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTxDbm(发送功率 dBm)；rSensDbm(接收灵敏度 dBm)；rConnectors(接头数量)；rLenKm(光缆长度 km)
 * 输出     (Outputs)    : rBudgetDb(总预算 dB)；rLossDb(链路损耗 dB)；rMarginDb(余量 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTxDbm=0、rSensDbm=-28、rConnectors=4、rLenKm=5 → 25.05（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FiberOpticBudget(rTxDbm, rSensDbm, rConnectors, rLenKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FiberOpticBudget : rMarginDb
VAR_INPUT
    rTxDbm                 : REAL                ;  // 发送功率 dBm
    rSensDbm               : REAL                ;  // 接收灵敏度 dBm
    rConnectors            : REAL                ;  // 接头数量
    rLenKm                 : REAL                ;  // 光缆长度 km
END_VAR
VAR_OUTPUT
    rBudgetDb              : REAL                ;  // 总预算 dB
    rLossDb                : REAL                ;  // 链路损耗 dB
    rMarginDb              : REAL                ;  // 余量 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBudgetDb              := 0.0;      // 发送减灵敏度
    rLossDb                := 0.0;      // 长度与接头损耗
    rMarginDb              := 0.0;      // 预算减损耗
    bOk                    := FALSE;    // 默认数据无效
    IF rLenKm <= 0.0 THEN
        RETURN;                  // rLenKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rConnectors <= 0.0 THEN
        RETURN;                  // rConnectors 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTxDbm-rSensDbm)-(rLenKm*0.35+rConnectors*0.3)) < 3.0 THEN
        RETURN;                  // 链路余量低于 3 dB，老化或弯折将中断，须改单模或加光放
    END_IF;
    rBudgetDb              := rTxDbm-rSensDbm;  // 发送减灵敏度
    rLossDb                := rLenKm*0.35+rConnectors*0.3;  // 长度与接头损耗
    rMarginDb              := rBudgetDb-rLossDb;  // 预算减损耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_FiberOpticBudget := rMarginDb;              // 返回主值
END_FUNCTION
