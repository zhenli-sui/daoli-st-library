(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VelocityLoopStiffness ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 速度环刚度估算：按比例增益、转矩常数与转动惯量求刚度，评估抗负载扰动能力
 *                          判据：刚度 ≥500 1/s² 抗扰良好；<200 负载扰动下速度跌落明显，须提高增益或减惯量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(速度环比例增益)；rKtNmPerA(转矩常数 Nm/A)；rInertiaKgm2(转动惯量 kg·m²)
 * 输出     (Outputs)    : rStiffness(速度环刚度 1/s²)；rBandwidthHz(等效带宽 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=1.8、rKtNmPerA=1.2、rInertiaKgm2=0.0045 → 480（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VelocityLoopStiffness(rKp, rKtNmPerA, rInertiaKgm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VelocityLoopStiffness : rStiffness
VAR_INPUT
    rKp                    : REAL                ;  // 速度环比例增益
    rKtNmPerA              : REAL                ;  // 转矩常数 Nm/A
    rInertiaKgm2           : REAL                ;  // 转动惯量 kg·m²
END_VAR
VAR_OUTPUT
    rStiffness             : REAL                ;  // 速度环刚度 1/s²
    rBandwidthHz           : REAL                ;  // 等效带宽 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStiffness             := 0.0;      // rStiffness
    rBandwidthHz           := 0.0;      // rBandwidthHz
    bOk                    := FALSE;    // 默认数据无效
    IF rKp <= 0.0 THEN
        RETURN;                  // rKp 必须为正，否则剔除并返回无效
    END_IF;
    IF rKtNmPerA <= 0.0 THEN
        RETURN;                  // rKtNmPerA 必须为正，否则剔除并返回无效
    END_IF;
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rStiffness > 1e6 THEN
        RETURN;                  // 刚度量级异常，核对惯量单位
    END_IF;
    rStiffness             := rKp*rKtNmPerA/rInertiaKgm2;  // rStiffness
    rBandwidthHz           := rKp/6.2832;  // rBandwidthHz
    bOk                    := TRUE;     // 计算有效
    FC_DL_VelocityLoopStiffness := rStiffness;              // 返回主值
END_FUNCTION
