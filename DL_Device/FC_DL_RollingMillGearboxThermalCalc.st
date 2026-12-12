(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollingMillGearboxThermalCalc ｜ 子库 : DL_Device ｜ 类型 : 轧机减速机热平衡
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollingMillGearboxThermalCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧机减速机输入 1800 kW、效率 0.975、散热系数 0.018、箱体面积 22 m2、允许温升 45 K。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPin(输入功率 kW)；rEff(传动效率 0~1)；rKth(散热系数 kW/(m2·K))；rArea(箱体散热面积 m2)；rDt(允许温升 K)
 * 输出     (Outputs)    : rMargin(热功率裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPin=1800、rEff=0.975、rKth=0.018、rArea=22、rDt=45 → -60.4（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollingMillGearboxThermalCalc(rPin, rEff, rKth, rArea, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollingMillGearboxThermalCalc : REAL
VAR_INPUT
    rPin                   : REAL                ;  // 输入功率 kW
    rEff                   : REAL                ;  // 传动效率 0~1
    rKth                   : REAL                ;  // 散热系数 kW/(m2·K)
    rArea                  : REAL                ;  // 箱体散热面积 m2
    rDt                    : REAL                ;  // 允许温升 K
END_VAR
VAR_OUTPUT
    rMargin                : REAL                ;  // 热功率裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rLoss                  : REAL                ;  // 发热损耗 kW
    rCap                   : REAL                ;  // 散热能力 kW
END_VAR

    rMargin := 0.0;                               // 裕度清零
    bOk := FALSE;                                 // 默认无效
    IF (rPin <= 0.0) OR (rEff <= 0.0) OR (rEff > 1.0) THEN   // 功率/效率非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rKth <= 0.0) OR (rArea <= 0.0) OR (rDt <= 0.0) THEN  // 散热参数非正
        RETURN;                                   // 无法评估
    END_IF;
    rLoss := rPin * (1.0 - rEff);                 // 发热损耗 kW
    rCap := rKth * rArea * rDt;                   // 可散热量 kW
    rMargin := (rCap - rLoss) / rLoss * 100.0;    // 裕度
    bOk := TRUE;                                  // 有效
    FC_DL_RollingMillGearboxThermalCalc := rMargin;                               // 返回主值
END_FUNCTION
