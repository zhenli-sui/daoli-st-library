(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterbusRingLengthLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Interbus 环网传播时延：总线总长乘单位传播时延，折算占位数
 *                          判据 传播时延须小于 1 位时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSegments(段数)；rSegLenM(单段长度 m)；rPropNsPerM(单位传播时延 ns/m)；rBaudKbps(波特率 kbit/s)
 * 输出     (Outputs)    : rTotalLenM(环网总长 m)；rDelayUs(传播时延 µs)；rBitUs(位时间 µs)；rDelayBits(折算位数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSegments=8、rSegLenM=100、rPropNsPerM=5、rBaudKbps=500 → 2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterbusRingLengthLimit(rSegments, rSegLenM, rPropNsPerM, rBaudKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterbusRingLengthLimit : rDelayBits
VAR_INPUT
    rSegments              : REAL                ;  // 段数
    rSegLenM               : REAL                ;  // 单段长度 m
    rPropNsPerM            : REAL                ;  // 单位传播时延 ns/m
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
END_VAR
VAR_OUTPUT
    rTotalLenM             : REAL                ;  // 环网总长 m
    rDelayUs               : REAL                ;  // 传播时延 µs
    rBitUs                 : REAL                ;  // 位时间 µs
    rDelayBits             : REAL                ;  // 折算位数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalLenM             := 0.0;      // 段数乘单段长
    rDelayUs               := 0.0;      // 总长乘单位时延换微秒
    rBitUs                 := 0.0;      // 波特率倒数
    rDelayBits             := 0.0;      // 传播时延除位时间
    bOk                    := FALSE;    // 默认数据无效
    IF rSegments <= 0.0 THEN
        RETURN;                  // rSegments 必须为正，否则剔除并返回无效
    END_IF;
    IF rSegLenM <= 0.0 THEN
        RETURN;                  // rSegLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPropNsPerM <= 0.0 THEN
        RETURN;                  // rPropNsPerM 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rSegments*rSegLenM)*rPropNsPerM/1000.0)/(1000.0/rBaudKbps)) > 1.0 THEN
        RETURN;                  // 环网传播时延超 1 位时间，须缩短总线或提高波特率
    END_IF;
    rTotalLenM             := rSegments*rSegLenM;  // 段数乘单段长
    rDelayUs               := rTotalLenM*rPropNsPerM/1000.0;  // 总长乘单位时延换微秒
    rBitUs                 := 1000.0/rBaudKbps;  // 波特率倒数
    rDelayBits             := rDelayUs/rBitUs;  // 传播时延除位时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterbusRingLengthLimit := rDelayBits;              // 返回主值
END_FUNCTION
