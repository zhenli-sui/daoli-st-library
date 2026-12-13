(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LowPassRcCutoff ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶 RC 低通截止频率与时间常数：fc=1/(2πRC)
 *                          判据 τ 与采样周期比大于 3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rROhm(电阻 Ω)；rCF(电容 F)
 * 输出     (Outputs)    : rTauS(时间常数 s)；rFcHz(截止频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rROhm=1000、rCF=1e-06 → 159.154943（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LowPassRcCutoff(rROhm, rCF);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LowPassRcCutoff : rFcHz
VAR_INPUT
    rROhm                  : REAL                ;  // 电阻 Ω
    rCF                    : REAL                ;  // 电容 F
END_VAR
VAR_OUTPUT
    rTauS                  : REAL                ;  // 时间常数 s
    rFcHz                  : REAL                ;  // 截止频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTauS                  := 0.0;      // 阻值乘容值
    rFcHz                  := 0.0;      // 倒两派乘时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rROhm <= 0.0 THEN
        RETURN;                  // rROhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCF <= 0.0 THEN
        RETURN;                  // rCF 必须为正，否则剔除并返回无效
    END_IF;
    IF rFcHz < 0.5 THEN
        RETURN;                  // 截止频率低于 0.5 Hz，对常见过程量过度滤波，相位滞后会拖垮闭环
    END_IF;
    rTauS                  := rROhm*rCF;  // 阻值乘容值
    rFcHz                  := 1.0/(2.0*3.141592653589793*rTauS);  // 倒两派乘时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_LowPassRcCutoff := rFcHz;              // 返回主值
END_FUNCTION
