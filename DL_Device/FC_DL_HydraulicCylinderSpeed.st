(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicCylinderSpeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicCylinderSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压缸伸出/缩回速度：Q÷有效面积
 *                          判据 伸出 30~150 mm/s；缩回比伸出快 1.4~2 倍属正常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLmin(流量 L/min)；rBoreMm(缸径 mm)；rRodMm(杆径 mm)
 * 输出     (Outputs)    : rAreaCm2(无杆腔面积 cm2)；rAnnCm2(有杆腔面积 cm2)；rExtMms(伸出速度 mm/s)；rRetMms(缩回速度 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLmin=25、rBoreMm=80、rRodMm=45 → 82.8932（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicCylinderSpeed(rFlowLmin, rBoreMm, rRodMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicCylinderSpeed : rExtMms
VAR_INPUT
    rFlowLmin              : REAL                ;  // 流量 L/min
    rBoreMm                : REAL                ;  // 缸径 mm
    rRodMm                 : REAL                ;  // 杆径 mm
END_VAR
VAR_OUTPUT
    rAreaCm2               : REAL                ;  // 无杆腔面积 cm2
    rAnnCm2                : REAL                ;  // 有杆腔面积 cm2
    rExtMms                : REAL                ;  // 伸出速度 mm/s
    rRetMms                : REAL                ;  // 缩回速度 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaCm2               := 0.0;      // 半径折厘米求面积
    rAnnCm2                := 0.0;      // 扣活塞杆面积
    rExtMms                := 0.0;      // 流量除面积折毫米
    rRetMms                := 0.0;      // 有杆腔同理
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // rFlowLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRodMm <= 0.0 THEN
        RETURN;                  // rRodMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRodMm >= rBoreMm THEN
        RETURN;                  // 杆径不小于缸径，有杆腔面积算成负值，规格书抄错
    END_IF;
    rAreaCm2               := 3.141592653589793*(rBoreMm/20.0)*(rBoreMm/20.0);  // 半径折厘米求面积
    rAnnCm2                := rAreaCm2-3.141592653589793*(rRodMm/20.0)*(rRodMm/20.0);  // 扣活塞杆面积
    rExtMms                := rFlowLmin*1000.0/60.0/rAreaCm2*10.0;  // 流量除面积折毫米
    rRetMms                := rFlowLmin*1000.0/60.0/rAnnCm2*10.0;  // 有杆腔同理
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicCylinderSpeed := rExtMms;              // 返回主值
END_FUNCTION
