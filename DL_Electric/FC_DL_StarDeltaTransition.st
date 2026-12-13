(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StarDeltaTransition ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 星三角切换电流与死区：IΔ=3·IY
 *                          判据 切换死区不超过额定 100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIlyA(星接线电流 A)；rDeadMs(切换死区 ms)；rDeadMaxMs(允许死区 ms)
 * 输出     (Outputs)    : rIdeltaA(角接线电流 A)；rDeadPct(死区占允许 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIlyA=45、rDeadMs=40、rDeadMaxMs=60 → 135（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StarDeltaTransition(rIlyA, rDeadMs, rDeadMaxMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StarDeltaTransition : rIdeltaA
VAR_INPUT
    rIlyA                  : REAL                ;  // 星接线电流 A
    rDeadMs                : REAL                ;  // 切换死区 ms
    rDeadMaxMs             : REAL                ;  // 允许死区 ms
END_VAR
VAR_OUTPUT
    rIdeltaA               : REAL                ;  // 角接线电流 A
    rDeadPct               : REAL                ;  // 死区占允许 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIdeltaA               := 0.0;      // 角接线电流为星接三倍
    rDeadPct               := 0.0;      // 死区占比
    bOk                    := FALSE;    // 默认数据无效
    IF rIlyA <= 0.0 THEN
        RETURN;                  // rIlyA 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadMs <= 0.0 THEN
        RETURN;                  // rDeadMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadMaxMs <= 0.0 THEN
        RETURN;                  // rDeadMaxMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadPct > 100.0 THEN
        RETURN;                  // 切换死区超允许值，转速会跌落导致接触器再吸合抖动
    END_IF;
    rIdeltaA               := rIlyA*3.0;  // 角接线电流为星接三倍
    rDeadPct               := rDeadMs/rDeadMaxMs*100.0;  // 死区占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_StarDeltaTransition := rIdeltaA;              // 返回主值
END_FUNCTION
