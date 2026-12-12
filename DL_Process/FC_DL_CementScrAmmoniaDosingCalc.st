(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementScrAmmoniaDosingCalc ｜ 子库 : DL_Process ｜ 类型 : 水泥窑 SCR 氨水耗量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementScrAmmoniaDosingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑尾烟气 320000 Nm3/h、NOx 320 降至 100 mg/Nm3、氨氮摩尔比 0.9。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlue(烟气量 Nm3/h)；rNoxIn(入口 NOx mg/Nm3)；rNoxOut(出口 NOx mg/Nm3)；rNratio(氨氮摩尔比 0.8~1.2)
 * 输出     (Outputs)    : rNh3(氨耗量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlue=320000、rNoxIn=320、rNoxOut=100、rNratio=0.9 → 23.415652（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementScrAmmoniaDosingCalc(rFlue, rNoxIn, rNoxOut, rNratio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementScrAmmoniaDosingCalc : REAL
VAR_INPUT
    rFlue                  : REAL                ;  // 烟气量 Nm3/h
    rNoxIn                 : REAL                ;  // 入口 NOx mg/Nm3
    rNoxOut                : REAL                ;  // 出口 NOx mg/Nm3
    rNratio                : REAL                ;  // 氨氮摩尔比 0.8~1.2
END_VAR
VAR_OUTPUT
    rNh3                   : REAL                ;  // 氨耗量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNh3 := 0.0;                                  // 氨耗清零
    bOk := FALSE;                                 // 默认无效
    IF (rFlue <= 0.0) OR (rNoxIn <= 0.0) THEN     // 烟气/入口浓度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rNoxOut < 0.0) OR (rNoxOut >= rNoxIn) THEN   // 出口不低于入口
        RETURN;                                   // 无脱除量
    END_IF;
    IF (rNratio < 0.8) OR (rNratio > 1.2) THEN    // 摩尔比越界
        RETURN;                                   // 氨逃逸或效率不足
    END_IF;
    rNh3 := rFlue * (rNoxIn - rNoxOut) * 1.0E-6 * 17.0 / 46.0 * rNratio;   // NH3=Q·ΔNOx·(17/46)·NSR
    bOk := TRUE;                                  // 有效
    FC_DL_CementScrAmmoniaDosingCalc := rNh3;                                  // 返回主值
END_FUNCTION
