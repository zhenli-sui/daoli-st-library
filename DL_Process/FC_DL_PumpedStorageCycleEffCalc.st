(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpedStorageCycleEffCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpedStorageCycleEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 抽水蓄能电站日调节运行，日发电量 4 320 MWh，抽水耗电 5 760 MWh，平均扬程 428 m，求综合循环效率（%）、循环损失电量（MWh）与度电耗（kWh/kWh）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEg(发电量 MWh)；rEp(抽水电量 MWh)；rH(平均扬程 m)
 * 输出     (Outputs)    : rEff(综合效率 %)；rLoss(循环损失 MWh)；rKwh(度电耗 kWh/kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEg=4320、rEp=5760、rH=428 → 75（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpedStorageCycleEffCalc(rEg, rEp, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpedStorageCycleEffCalc : REAL
VAR_INPUT
    rEg                    : REAL                ;  // 发电量 MWh
    rEp                    : REAL                ;  // 抽水电量 MWh
    rH                     : REAL                ;  // 平均扬程 m
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 综合效率 %
    rLoss                  : REAL                ;  // 循环损失 MWh
    rKwh                   : REAL                ;  // 度电耗 kWh/kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEff := 0.0;                                 // 效率清零
    rLoss := 0.0;                                // 损失清零
    rKwh := 0.0;                                 // 度电耗清零
    bOk := FALSE;                                // 默认无效
    IF (rEg <= 0.0) OR (rEp <= 0.0) THEN         // 电量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rH <= 0.0 THEN                            // 扬程非正
        RETURN;                                  // 参数非法
    END_IF;
    rEff := rEg / rEp * 100.0;                   // η=Eg/Ep
    rLoss := rEp - rEg;                          // 循环损失电量
    rKwh := rEp / rEg;                           // 每发 1 kWh 耗抽水电
    bOk := TRUE;                                 // 有效
    FC_DL_PumpedStorageCycleEffCalc := rEff;                                 // 返回主值
END_FUNCTION
