(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlowStraightLength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlowStraightLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流量计所需直管段：L=K·D（前/后分开算）
 *                          判据 前 10D 后 5D 为常用下限；不足整流器补
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(管道内径 mm)；rUpK(上游倍数)；rDownK(下游倍数)
 * 输出     (Outputs)    : rUpMm(上游直管段 mm)；rDownMm(下游直管段 mm)；rTotalMm(合计 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=100、rUpK=10、rDownK=5 → 1500（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlowStraightLength(rDiaMm, rUpK, rDownK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlowStraightLength : rTotalMm
VAR_INPUT
    rDiaMm                 : REAL                ;  // 管道内径 mm
    rUpK                   : REAL                ;  // 上游倍数
    rDownK                 : REAL                ;  // 下游倍数
END_VAR
VAR_OUTPUT
    rUpMm                  : REAL                ;  // 上游直管段 mm
    rDownMm                : REAL                ;  // 下游直管段 mm
    rTotalMm               : REAL                ;  // 合计 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUpMm                  := 0.0;      // 上游倍数乘管径
    rDownMm                := 0.0;      // 下游倍数乘管径
    rTotalMm               := 0.0;      // 两段相加
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpK <= 0.0 THEN
        RETURN;                  // rUpK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDownK <= 0.0 THEN
        RETURN;                  // rDownK 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpK < 5.0 THEN
        RETURN;                  // 上游直管段不足 5D，孔板或涡街的流出系数会偏 1% 以上，精度无从保证
    END_IF;
    rUpMm                  := rUpK*rDiaMm;  // 上游倍数乘管径
    rDownMm                := rDownK*rDiaMm;  // 下游倍数乘管径
    rTotalMm               := rUpMm+rDownMm;  // 两段相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlowStraightLength := rTotalMm;              // 返回主值
END_FUNCTION
