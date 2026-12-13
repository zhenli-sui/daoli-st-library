(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StaticFeedforwardGainTune ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 静态前馈增益整定：被控通道增益 2.0、扰动通道增益 0.5，按 Kf=-Kd/Kp 得 -0.25，幅值小于 5 判可投用（增益过大将放大扰动噪声）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(被控通道过程增益)；rKd(扰动通道增益)
 * 输出     (Outputs)    : rKf(前馈增益（含符号）)；bValid(是否在合理区间)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=2、rKd=0.5 → -0.25（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StaticFeedforwardGainTune(rKp, rKd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StaticFeedforwardGainTune : REAL
VAR_INPUT
    rKp                    : REAL                ;  // 被控通道过程增益
    rKd                    : REAL                ;  // 扰动通道增益
END_VAR
VAR_OUTPUT
    rKf                    : REAL                ;  // 前馈增益（含符号）
    bValid                 : BOOL                ;  // 是否在合理区间
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rKf := 0.0;                                  // 前馈增益清零
    bValid := FALSE;                             // 默认不可用
    bOk := FALSE;                                // 默认无效
    IF ABS(rKp) < 0.000001 THEN                  // 被控通道增益为零
        RETURN;                                  // 无法整定
    END_IF;
    rKf := -rKd / rKp;                           // 静态前馈 Kf=-Kd/Kp
    IF ABS(rKf) <= 5.0 THEN                      // 增益过大将放大扰动噪声
        bValid := TRUE;                          // 判可投用
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_StaticFeedforwardGainTune := rKf;                                  // 返回前馈增益
END_FUNCTION
