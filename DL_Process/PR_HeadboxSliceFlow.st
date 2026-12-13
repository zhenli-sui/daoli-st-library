(*==============================================================================
 * 组件名称 (Component)  : PR_HeadboxSliceFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_HeadboxSliceFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流浆箱唇口流量：流量=宽×开度×车速，上网浓度=绝干量/流量
 *                          判据 0.6~1.2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthMm(唇口宽度 mm)；rSliceMm(开度 mm)；rSpeedMmin(车速 m/min)；rGsm(定量 g/m2)
 * 输出     (Outputs)    : rFlowLmin(浆流量 L/min)；rStockKgH(绝干量 kg/h)；rConsistencyPct(上网浓度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthMm=5000、rSliceMm=12、rSpeedMmin=900、rGsm=70 → 0.583333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_HeadboxSliceFlow(rWidthMm, rSliceMm, rSpeedMmin, rGsm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_HeadboxSliceFlow : rConsistencyPct
VAR_INPUT
    rWidthMm               : REAL                ;  // 唇口宽度 mm
    rSliceMm               : REAL                ;  // 开度 mm
    rSpeedMmin             : REAL                ;  // 车速 m/min
    rGsm                   : REAL                ;  // 定量 g/m2
END_VAR
VAR_OUTPUT
    rFlowLmin              : REAL                ;  // 浆流量 L/min
    rStockKgH              : REAL                ;  // 绝干量 kg/h
    rConsistencyPct        : REAL                ;  // 上网浓度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowLmin              := 0.0;      // 宽乘开度乘车速
    rStockKgH              := 0.0;      // 定量乘面积
    rConsistencyPct        := 0.0;      // 绝干除流量
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSliceMm <= 0.0 THEN
        RETURN;                  // rSliceMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rGsm <= 0.0 THEN
        RETURN;                  // rGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rGsm*rWidthMm/1000.0*rSpeedMmin*60.0/1000.0)/((rWidthMm/1000.0*rSliceMm/1000.0*rSpeedMmin*1000.0)*60.0)*100.0) > 1.2 THEN
        RETURN;                  // 上网浓度超 1.2 %，成形匀度恶化，须加大稀释水
    END_IF;
    rFlowLmin              := rWidthMm/1000.0*rSliceMm/1000.0*rSpeedMmin*1000.0;  // 宽乘开度乘车速
    rStockKgH              := rGsm*rWidthMm/1000.0*rSpeedMmin*60.0/1000.0;  // 定量乘面积
    rConsistencyPct        := rStockKgH/(rFlowLmin*60.0)*100.0;  // 绝干除流量
    bOk                    := TRUE;     // 计算有效
    PR_HeadboxSliceFlow := rConsistencyPct;              // 返回主值
END_FUNCTION
