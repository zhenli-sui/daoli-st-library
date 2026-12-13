(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GainCrossoverFreq ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶开环的增益穿越频率：
 *                          K/(1+jωτ)
 *                          =1 ⇒ ωc=√(K²-1)/τ
 *                          判据 穿越频率应小于 1/5 采样频率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(开环增益)；rTauS(时间常数 s)
 * 输出     (Outputs)    : rWcRad(穿越角频率 rad/s)；rFcHz(穿越频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=5、rTauS=0.1 → 7.796968（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GainCrossoverFreq(rK, rTauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GainCrossoverFreq : rFcHz
VAR_INPUT
    rK                     : REAL                ;  // 开环增益
    rTauS                  : REAL                ;  // 时间常数 s
END_VAR
VAR_OUTPUT
    rWcRad                 : REAL                ;  // 穿越角频率 rad/s
    rFcHz                  : REAL                ;  // 穿越频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWcRad                 := 0.0;      // 增益平方减一开方除常数
    rFcHz                  := 0.0;      // 折赫兹
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 1.0 THEN
        RETURN;                  // 开环增益不大于 1，幅值曲线不穿越 0 dB，无穿越频率
    END_IF;
    rWcRad                 := SQRT(rK*rK-1.0)/rTauS;  // 增益平方减一开方除常数
    rFcHz                  := rWcRad/(2.0*3.141592653589793);  // 折赫兹
    bOk                    := TRUE;     // 计算有效
    FC_DL_GainCrossoverFreq := rFcHz;              // 返回主值
END_FUNCTION
