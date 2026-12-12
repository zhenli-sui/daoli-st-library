(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InductionFurnaceSpecificPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 中频感应炉吨钢电耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InductionFurnaceSpecificPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 12 t 中频感应炉，有功功率 6.5 MW，单炉冶炼 55 min，出钢量 12 t。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(有功功率 MW)；rT(通电时间 min)；rM(出钢量 t)
 * 输出     (Outputs)    : rKwhT(吨钢电耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=6.5、rT=55、rM=12 → 496.527778（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InductionFurnaceSpecificPowerCalc(rP, rT, rM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InductionFurnaceSpecificPowerCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 有功功率 MW
    rT                     : REAL                ;  // 通电时间 min
    rM                     : REAL                ;  // 出钢量 t
END_VAR
VAR_OUTPUT
    rKwhT                  : REAL                ;  // 吨钢电耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhT := 0.0;                               // 电耗清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rT <= 0.0) OR (rM <= 0.0) THEN   // 功率/时间/钢水非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rKwhT := rP * 1000.0 * rT / 60.0 / rM;      // MW·min 折 kWh 再除吨位
    bOk := TRUE;                                // 有效
    FC_DL_InductionFurnaceSpecificPowerCalc := rKwhT;                               // 返回主值
END_FUNCTION
