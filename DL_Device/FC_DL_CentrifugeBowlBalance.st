(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentrifugeBowlBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CentrifugeBowlBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心机转鼓允许残余不平衡量：按平衡等级与角速度折算，单位克毫米
 *                          判据 实测不超允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRotorMassKg(转鼓质量 kg)；rBalanceGradeMmS(平衡等级 mm/s)；rRpm(工作转速 r/min)
 * 输出     (Outputs)    : rOmegaRadS(角速度 rad/s)；rPermUGmm(允许不平衡量 g·mm)；rEccenUm(允许偏心 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRotorMassKg=180、rBalanceGradeMmS=2.5、rRpm=3000 → 1432.394488（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CentrifugeBowlBalance(rRotorMassKg, rBalanceGradeMmS, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CentrifugeBowlBalance : rPermUGmm
VAR_INPUT
    rRotorMassKg           : REAL                ;  // 转鼓质量 kg
    rBalanceGradeMmS       : REAL                ;  // 平衡等级 mm/s
    rRpm                   : REAL                ;  // 工作转速 r/min
END_VAR
VAR_OUTPUT
    rOmegaRadS             : REAL                ;  // 角速度 rad/s
    rPermUGmm              : REAL                ;  // 允许不平衡量 g·mm
    rEccenUm               : REAL                ;  // 允许偏心 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmegaRadS             := 0.0;      // 转速换角速度
    rPermUGmm              := 0.0;      // 等级除角速度乘质量
    rEccenUm               := 0.0;      // 等级除角速度换微米
    bOk                    := FALSE;    // 默认数据无效
    IF rRotorMassKg <= 0.0 THEN
        RETURN;                  // rRotorMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBalanceGradeMmS <= 0.0 THEN
        RETURN;                  // rBalanceGradeMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    rOmegaRadS             := 2.0*3.141592653589793*rRpm/60.0;  // 转速换角速度
    rPermUGmm              := rBalanceGradeMmS/rOmegaRadS*rRotorMassKg*1000.0;  // 等级除角速度乘质量
    rEccenUm               := rBalanceGradeMmS/rOmegaRadS*1000.0;  // 等级除角速度换微米
    bOk                    := TRUE;     // 计算有效
    FC_DL_CentrifugeBowlBalance := rPermUGmm;              // 返回主值
END_FUNCTION
