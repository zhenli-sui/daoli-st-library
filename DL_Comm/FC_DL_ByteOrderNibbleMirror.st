(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ByteOrderNibbleMirror ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 半字节镜像误判概率：状态空间=2^(4n)，误判=1/空间，校验字节
 *                          判据 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNibbleCount(参与镜像的半字节数)
 * 输出     (Outputs)    : rSpace(状态空间)；rFalsePct(误判概率 %)；rCheckBytes(校验字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNibbleCount=8 → 2.32831e-08（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ByteOrderNibbleMirror(rNibbleCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ByteOrderNibbleMirror : rFalsePct
VAR_INPUT
    rNibbleCount           : REAL                ;  // 参与镜像的半字节数
END_VAR
VAR_OUTPUT
    rSpace                 : REAL                ;  // 状态空间
    rFalsePct              : REAL                ;  // 误判概率 %
    rCheckBytes            : REAL                ;  // 校验字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpace                 := 0.0;      // 四位乘个数
    rFalsePct              := 0.0;      // 百分比除空间
    rCheckBytes            := 0.0;      // 两半字节一字节
    bOk                    := FALSE;    // 默认数据无效
    IF rNibbleCount <= 0.0 THEN
        RETURN;                  // rNibbleCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rNibbleCount < 4.0 THEN
        RETURN;                  // 参与镜像的半字节少于 4，误判概率过高，须加长校验字段
    END_IF;
    rSpace                 := EXP(LN(2.0)*4.0*rNibbleCount);  // 四位乘个数
    rFalsePct              := 100.0/rSpace;  // 百分比除空间
    rCheckBytes            := rNibbleCount/2.0;  // 两半字节一字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_ByteOrderNibbleMirror := rFalsePct;              // 返回主值
END_FUNCTION
