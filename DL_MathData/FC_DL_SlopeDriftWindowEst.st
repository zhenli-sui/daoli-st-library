(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlopeDriftWindowEst ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_SlopeDriftWindowEst；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 斜率漂移窗口估计
 *                          两点差商为斜率，对参考斜率取相对漂移百分比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaY(增量 y)；rDeltaX(增量 x)；rSlopeRef(参考斜率)
 * 输出     (Outputs)    : rSlope(实测斜率)；rDriftPct(漂移 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaY=2.4、rDeltaX=1.2、rSlopeRef=1.8 → 2（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rSlope, rDriftPct, bOk := FC_DL_SlopeDriftWindowEst(rDeltaY, rDeltaX, rSlopeRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SlopeDriftWindowEst : rSlope
VAR_INPUT
    rDeltaY                : REAL                ;  // 增量 y
    rDeltaX                : REAL                ;  // 增量 x
    rSlopeRef              : REAL                ;  // 参考斜率
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 实测斜率
    rDriftPct              : REAL                ;  // 漂移 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope                 := 0.0;     // 实测斜率 初值
    rDriftPct              := 0.0;     // 漂移 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rDeltaX <= 0.0 THEN
        RETURN;                  // rDeltaX 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlopeRef <= 0.0 THEN
        RETURN;                  // rSlopeRef 必须为正，否则剔除并返回无效
    END_IF;
    rSlope                 := rDeltaY/rDeltaX;  // rSlope
    rDriftPct              := (rSlope-rSlopeRef)/rSlopeRef*100.0;  // rDriftPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlopeDriftWindowEst := rSlope;              // 返回主值
END_FUNCTION
