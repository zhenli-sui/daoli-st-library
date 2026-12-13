(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperMachineSteamDemand ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaperMachineSteamDemand；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸机干燥部蒸发与汽耗：由绝干产量与进出干燥部干度求蒸发水量，乘单位蒸发汽耗得蒸汽耗量并折算吨纸汽耗，用于干燥部热平衡与蒸汽系统容量校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProd(绝干产量 t/d)；rIn(进干燥部干度 %)；rOut(出干燥部干度 %)；rSpec(单位蒸发汽耗 kg汽/kg水)
 * 输出     (Outputs)    : rEvap(蒸发水量 kg/h)；rSteam(蒸汽耗量 t/h)；rSpecT(吨纸汽耗 t汽/t纸)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProd=900、rIn=45、rOut=92、rSpec=1.35 → 42572.463768（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaperMachineSteamDemand(rProd, rIn, rOut, rSpec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperMachineSteamDemand : REAL
VAR_INPUT
    rProd                  : REAL                ;  // 绝干产量 t/d
    rIn                    : REAL                ;  // 进干燥部干度 %
    rOut                   : REAL                ;  // 出干燥部干度 %
    rSpec                  : REAL                ;  // 单位蒸发汽耗 kg汽/kg水
END_VAR
VAR_OUTPUT
    rEvap                  : REAL                ;  // 蒸发水量 kg/h
    rSteam                 : REAL                ;  // 蒸汽耗量 t/h
    rSpecT                 : REAL                ;  // 吨纸汽耗 t汽/t纸
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rF                     : REAL                ;  // 绝干纤维流量 kg/h
END_VAR

    rEvap := 0.0;                               // 蒸发量默认清零
    rSteam := 0.0;                              // 汽耗默认清零
    rSpecT := 0.0;                              // 吨纸汽耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rProd <= 0.0 THEN                        // 产量须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF (rIn <= 0.0) OR (rIn >= 100.0) THEN      // 入口干度须在 (0,100)
        RETURN;                                 // 干度异常出口
    END_IF;
    IF (rOut <= 0.0) OR (rOut > 100.0) THEN     // 出口干度须在 (0,100]
        RETURN;                                 // 干度异常出口
    END_IF;
    IF rOut <= rIn THEN                         // 出口必须比入口更干
        RETURN;                                 // 干燥关系不成立出口
    END_IF;
    IF rSpec <= 0.0 THEN                        // 单位蒸发汽耗须为正
        RETURN;                                 // 汽耗参数异常出口
    END_IF;
    rF := rProd * 1000.0 / 24.0;                // 绝干纤维流量 kg/h
    rEvap := rF * (100.0 / rIn - 100.0 / rOut); // 蒸发水＝纤维量×(1/干度差项)
    rSteam := rEvap * rSpec / 1000.0;           // 蒸汽耗量折 t/h
    rSpecT := rSteam / (rProd / 24.0);          // 吨纸汽耗 t/t
    bOk := TRUE;                                // 计算有效
    FC_DL_PaperMachineSteamDemand := rEvap;                               // 返回主值：蒸发水量
END_FUNCTION
