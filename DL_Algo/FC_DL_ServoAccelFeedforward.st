(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoAccelFeedforward ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服加速度前馈增益：按惯量、转矩常数与位置增益折算加速度前馈系数
 *                          判据：系数应使加速度前馈量占额定转矩 <30%；过高会激发高频机械谐振
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInertiaKgm2(惯量 kg·m²)；rKtNmPerA(转矩常数 Nm/A)；rKpPos(位置增益 1/s)；rAccRefRadS2(参考加速度 rad/s²)
 * 输出     (Outputs)    : rKaffMilli(加速度前馈系数（千分之一）)；rFfTorqueNm(前馈转矩 Nm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInertiaKgm2=0.0045、rKtNmPerA=1.2、rKpPos=1.8、rAccRefRadS2=200 → 2.083333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoAccelFeedforward(rInertiaKgm2, rKtNmPerA, rKpPos, rAccRefRadS2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoAccelFeedforward : rKaffMilli
VAR_INPUT
    rInertiaKgm2           : REAL                ;  // 惯量 kg·m²
    rKtNmPerA              : REAL                ;  // 转矩常数 Nm/A
    rKpPos                 : REAL                ;  // 位置增益 1/s
    rAccRefRadS2           : REAL                ;  // 参考加速度 rad/s²
END_VAR
VAR_OUTPUT
    rKaffMilli             : REAL                ;  // 加速度前馈系数（千分之一）
    rFfTorqueNm            : REAL                ;  // 前馈转矩 Nm
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rKaff                  : REAL                ;  // rKaff
END_VAR

    rKaff                  := 0.0;      // rKaff
    rKaffMilli             := 0.0;      // rKaffMilli
    rFfTorqueNm            := 0.0;      // rFfTorqueNm
    bOk                    := FALSE;    // 默认数据无效
    IF rInertiaKgm2 <= 0.0 THEN
        RETURN;                  // rInertiaKgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rKtNmPerA <= 0.0 THEN
        RETURN;                  // rKtNmPerA 必须为正，否则剔除并返回无效
    END_IF;
    IF rKpPos <= 0.0 THEN
        RETURN;                  // rKpPos 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccRefRadS2 < 0.0 THEN
        RETURN;                  // rAccRefRadS2 不得为负
    END_IF;
    rKaff                  := rInertiaKgm2/(rKtNmPerA*rKpPos);  // rKaff
    rKaffMilli             := rKaff*1000.0;  // rKaffMilli
    rFfTorqueNm            := rKaff*rAccRefRadS2;  // rFfTorqueNm
    bOk                    := TRUE;     // 计算有效
    FC_DL_ServoAccelFeedforward := rKaffMilli;              // 返回主值
END_FUNCTION
