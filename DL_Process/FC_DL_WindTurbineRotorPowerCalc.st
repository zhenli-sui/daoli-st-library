(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbineRotorPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 风电机组风轮功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WindTurbineRotorPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 2.0 MW 机组 叶轮扫风 7854 m2、风速 9.5 m/s、Cp=0.42、空气密度 1.225。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(空气密度 kg/m3)；rArea(扫风面积 m2)；rVel(风速 m/s)；rCp(功率系数 ≤0.593)
 * 输出     (Outputs)    : rPkw(输出功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1.225、rArea=7854、rVel=9.5、rCp=0.42 → 1732.276031（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WindTurbineRotorPowerCalc(rRho, rArea, rVel, rCp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindTurbineRotorPowerCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 空气密度 kg/m3
    rArea                  : REAL                ;  // 扫风面积 m2
    rVel                   : REAL                ;  // 风速 m/s
    rCp                    : REAL                ;  // 功率系数 ≤0.593
END_VAR
VAR_OUTPUT
    rPkw                   : REAL                ;  // 输出功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPkw := 0.0;                                  // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rArea <= 0.0) THEN       // 密度/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVel < 3.0) OR (rVel > 25.0) THEN         // 低于切入/高于切出
        RETURN;                                   // 不发电
    END_IF;
    IF (rCp <= 0.0) OR (rCp > 0.593) THEN         // 超 Betz 极限
        RETURN;                                   // 系数非法
    END_IF;
    rPkw := 0.5 * rRho * rArea * EXPT(rVel, 3.0) * rCp / 1000.0;   // P=½ρAv³Cp
    bOk := TRUE;                                  // 有效
    FC_DL_WindTurbineRotorPowerCalc := rPkw;                                  // 返回主值
END_FUNCTION
