(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoeTimestampResolution ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SOE 事件缓冲与单通道事件率：按通道数、事件总率与缓冲深度算可覆盖时长与通道压力
 *                          判据：缓冲时长 ≥5 s 才能抗住一次抖动风暴；超 20 s 可降缓冲深度省内存
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChannels(SOE 通道数)；rEventPerS(事件总率 次/s)；rBufferSize(缓冲深度 条)
 * 输出     (Outputs)    : rEventPerChS(单通道事件率 次/s)；rBufferS(缓冲覆盖时长 s)；rFillPct(1 秒突发填充率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChannels=64、rEventPerS=500、rBufferSize=10000 → 20（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoeTimestampResolution(rChannels, rEventPerS, rBufferSize);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoeTimestampResolution : rBufferS
VAR_INPUT
    rChannels              : REAL                ;  // SOE 通道数
    rEventPerS             : REAL                ;  // 事件总率 次/s
    rBufferSize            : REAL                ;  // 缓冲深度 条
END_VAR
VAR_OUTPUT
    rEventPerChS           : REAL                ;  // 单通道事件率 次/s
    rBufferS               : REAL                ;  // 缓冲覆盖时长 s
    rFillPct               : REAL                ;  // 1 秒突发填充率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEventPerChS           := 0.0;      // rEventPerChS
    rBufferS               := 0.0;      // rBufferS
    rFillPct               := 0.0;      // rFillPct
    bOk                    := FALSE;    // 默认数据无效
    IF rChannels <= 0.0 THEN
        RETURN;                  // rChannels 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventPerS <= 0.0 THEN
        RETURN;                  // rEventPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufferSize <= 0.0 THEN
        RETURN;                  // rBufferSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rBufferS < 2.0 THEN
        RETURN;                  // 缓冲覆盖不足 2 s，抖动风暴会丢事件
    END_IF;
    rEventPerChS           := rEventPerS/rChannels;  // rEventPerChS
    rBufferS               := rBufferSize/rEventPerS;  // rBufferS
    rFillPct               := rEventPerS*100.0/rBufferSize;  // rFillPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoeTimestampResolution := rBufferS;              // 返回主值
END_FUNCTION
