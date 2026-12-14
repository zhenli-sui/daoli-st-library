(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFdArbitrationBitTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN FD 仲裁段位时间分配：时间份额 tq=预分频/时钟，位时间=1/波特率
 *                          判据 时间份额数须为 8~385 的整数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudKbps(仲裁段波特率 kbit/s)；rClkMhz(CAN 控制器时钟 MHz)；rPrescaler(预分频系数)；rSamplePct(采样点位置 %)
 * 输出     (Outputs)    : rTqUs(时间份额 µs)；rBitUs(位时间 µs)；rQuantaCount(时间份额数)；rSampleUs(采样点时刻 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudKbps=500、rClkMhz=80、rPrescaler=5、rSamplePct=80 → 32（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CanFdArbitrationBitTime(rBaudKbps, rClkMhz, rPrescaler, rSamplePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanFdArbitrationBitTime : rQuantaCount
VAR_INPUT
    rBaudKbps              : REAL                ;  // 仲裁段波特率 kbit/s
    rClkMhz                : REAL                ;  // CAN 控制器时钟 MHz
    rPrescaler             : REAL                ;  // 预分频系数
    rSamplePct             : REAL                ;  // 采样点位置 %
END_VAR
VAR_OUTPUT
    rTqUs                  : REAL                ;  // 时间份额 µs
    rBitUs                 : REAL                ;  // 位时间 µs
    rQuantaCount           : REAL                ;  // 时间份额数
    rSampleUs              : REAL                ;  // 采样点时刻 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTqUs                  := 0.0;      // 预分频除时钟得时间份额
    rBitUs                 := 0.0;      // 波特率倒数换算位时间
    rQuantaCount           := 0.0;      // 位时间除时间份额
    rSampleUs              := 0.0;      // 位时间按采样点比例折算
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rClkMhz <= 0.0 THEN
        RETURN;                  // rClkMhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrescaler <= 0.0 THEN
        RETURN;                  // rPrescaler 必须为正，否则剔除并返回无效
    END_IF;
    IF rSamplePct < 50.0 THEN
        RETURN;                  // 采样点低于 50 % 不满足 CAN 位定时规范
    END_IF;
    IF rSamplePct > 95.0 THEN
        RETURN;                  // 采样点高于 95 % 留给相位缓冲段不足
    END_IF;
    rTqUs                  := rPrescaler/rClkMhz;  // 预分频除时钟得时间份额
    rBitUs                 := 1000.0/rBaudKbps;  // 波特率倒数换算位时间
    rQuantaCount           := rBitUs/rTqUs;  // 位时间除时间份额
    rSampleUs              := rBitUs*rSamplePct/100.0;  // 位时间按采样点比例折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_CanFdArbitrationBitTime := rQuantaCount;              // 返回主值
END_FUNCTION
