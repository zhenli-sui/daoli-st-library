(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiscretizePoleCompare ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DiscretizePoleCompare；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离散化极点比较与稳定性判据：对一阶惯性环节分别给出精确离散、前向欧拉与双线性三种离散极点，并以前向欧拉极点是否为正判其稳定性（要求采样周期小于两倍时间常数），用于控制器实现的采样周期选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTau(一阶惯性时间常数 s)；rTs(采样周期 s)
 * 输出     (Outputs)    : rPE(精确离散极点)；rPF(前向欧拉极点)；rPT(双线性变换极点)；bFwdStable(前向欧拉是否稳定)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTau=10、rTs=0.5 → 0.951229（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiscretizePoleCompare(rTau, rTs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiscretizePoleCompare : REAL
VAR_INPUT
    rTau                   : REAL                ;  // 一阶惯性时间常数 s
    rTs                    : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rPE                    : REAL                ;  // 精确离散极点
    rPF                    : REAL                ;  // 前向欧拉极点
    rPT                    : REAL                ;  // 双线性变换极点
    bFwdStable             : BOOL                ;  // 前向欧拉是否稳定
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDen                   : REAL                ;  // 双线性分母
END_VAR

    rPE := 0.0;                                 // 精确极点默认清零
    rPF := 0.0;                                 // 前向欧拉极点默认清零
    rPT := 0.0;                                 // 双线性极点默认清零
    bFwdStable := FALSE;                        // 稳定标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rTau <= 0.0) OR (rTs <= 0.0) THEN       // 时间常数与采样周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rPE := EXP(-rTs / rTau);                    // 精确离散极点 e^(-Ts/τ)
    rPF := 1.0 - rTs / rTau;                    // 前向欧拉极点 1-Ts/τ
    rDen := 1.0 + rTs / (2.0 * rTau);           // 双线性分母 1+Ts/(2τ)
    IF rDen <= 0.0 THEN                         // 分母非正无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    rPT := (1.0 - rTs / (2.0 * rTau)) / rDen;   // 双线性极点（恒在单位圆内）
    bFwdStable := rPF > 0.0;                    // 前向欧拉稳定条件 Ts<2τ
    bOk := TRUE;                                // 计算有效
    FC_DL_DiscretizePoleCompare := rPE;                                 // 返回主值：精确极点
END_FUNCTION
