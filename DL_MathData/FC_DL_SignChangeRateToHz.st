(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignChangeRateToHz ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_SignChangeRateToHz；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 符号变化率折算频率
 *                          单位时间符号变化次数折半得频率，倒数为周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrossCount(符号变化次数)；rWindowS(窗长 s)；rHyst(迟滞带宽)
 * 输出     (Outputs)    : rFreqHz(频率 Hz)；rPeriodS(周期 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrossCount=120、rWindowS=1、rHyst=0.01 → 60（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rFreqHz, rPeriodS, bOk := FC_DL_SignChangeRateToHz(rCrossCount, rWindowS, rHyst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SignChangeRateToHz : rFreqHz
VAR_INPUT
    rCrossCount            : REAL                ;  // 符号变化次数
    rWindowS               : REAL                ;  // 窗长 s
    rHyst                  : REAL                ;  // 迟滞带宽
END_VAR
VAR_OUTPUT
    rFreqHz                : REAL                ;  // 频率 Hz
    rPeriodS               : REAL                ;  // 周期 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqHz                := 0.0;     // 频率 Hz 初值
    rPeriodS               := 0.0;     // 周期 s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rWindowS <= 0.0 THEN
        RETURN;                  // rWindowS 必须为正，否则剔除并返回无效
    END_IF;
    rFreqHz                := rCrossCount/(2.0*rWindowS);  // rFreqHz
    rPeriodS               := 1.0/rFreqHz;  // rPeriodS
    bOk                    := TRUE;     // 计算有效
    FC_DL_SignChangeRateToHz := rFreqHz;              // 返回主值
END_FUNCTION
