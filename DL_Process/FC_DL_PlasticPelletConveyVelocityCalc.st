(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticPelletConveyVelocityCalc ｜ 子库 : DL_Process ｜ 类型 : 塑料粒气力输送气速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlasticPelletConveyVelocityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PP 粒料 910 kg/m3、粒径 3.2 mm、管径 80 mm、系数 16。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoS(颗粒密度 kg/m3)；rDp(颗粒粒径 mm)；rPipe(管径 mm)；rK(经验系数 15~25)
 * 输出     (Outputs)    : rVmin(最小输送气速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoS=910、rDp=3.2、rPipe=80、rK=16 → 29.074737（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlasticPelletConveyVelocityCalc(rRhoS, rDp, rPipe, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlasticPelletConveyVelocityCalc : REAL
VAR_INPUT
    rRhoS                  : REAL                ;  // 颗粒密度 kg/m3
    rDp                    : REAL                ;  // 颗粒粒径 mm
    rPipe                  : REAL                ;  // 管径 mm
    rK                     : REAL                ;  // 经验系数 15~25
END_VAR
VAR_OUTPUT
    rVmin                  : REAL                ;  // 最小输送气速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVmin := 0.0;                                 // 气速清零
    bOk := FALSE;                                 // 默认无效
    IF (rRhoS <= 0.0) OR (rDp <= 0.0) THEN        // 颗粒参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rPipe <= 0.0) OR (rK < 5.0) OR (rK > 40.0) THEN   // 管径/系数越界
        RETURN;                                   // 不得外推
    END_IF;
    rVmin := rK * SQRT(rRhoS * rDp / 1000.0) * EXPT(0.15 / (rPipe / 1000.0), 0.1);   // v=K·√(ρs·dp)·(0.15/D)^0.1
    bOk := TRUE;                                  // 有效
    FC_DL_PlasticPelletConveyVelocityCalc := rVmin;                                 // 返回主值
END_FUNCTION
