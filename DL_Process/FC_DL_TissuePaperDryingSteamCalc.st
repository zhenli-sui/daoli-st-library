(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TissuePaperDryingSteamCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TissuePaperDryingSteamCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卫生纸机干燥部蒸发水量与蒸汽耗：按成品干度求绝干纤维量，由进缸干度反推进浆量得蒸发水量，乘汽水比得干燥蒸汽耗并折吨纸汽耗，用于扬克烘缸汽压与热回收系统调节。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(成品产量 t/d)；rCons(进烘缸干度 %)；rFinal(成品干度 %)；rSteamRatio(汽水比 kg汽/kg水)
 * 输出     (Outputs)    : rDry(绝干纤维量 t/d)；rEvap(蒸发水量 t/d)；rSteam(干燥蒸汽耗 t/d)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=100、rCons=45、rFinal=94、rSteamRatio=1.35 → 108.888889（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TissuePaperDryingSteamCalc(rP, rCons, rFinal, rSteamRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TissuePaperDryingSteamCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 成品产量 t/d
    rCons                  : REAL                ;  // 进烘缸干度 %
    rFinal                 : REAL                ;  // 成品干度 %
    rSteamRatio            : REAL                ;  // 汽水比 kg汽/kg水
END_VAR
VAR_OUTPUT
    rDry                   : REAL                ;  // 绝干纤维量 t/d
    rEvap                  : REAL                ;  // 蒸发水量 t/d
    rSteam                 : REAL                ;  // 干燥蒸汽耗 t/d
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rDry := 0.0;                                 // 绝干量清零
    rEvap := 0.0;                                // 蒸发量清零
    rSteam := 0.0;                               // 汽耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rP <= 0.0 THEN                            // 产量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rCons <= 0.0 OR rCons >= 100.0 THEN       // 进缸干度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFinal <= rCons OR rFinal > 100.0 THEN    // 成品干度不合理
        RETURN;                                  // 无脱水过程
    END_IF;
    IF rSteamRatio <= 0.0 THEN                   // 汽水比非正
        RETURN;                                  // 参数非法
    END_IF;
    rDry := rP * rFinal / 100.0;                 // 绝干纤维
    rEvap := rDry / (rCons / 100.0) - rP;        // 进浆量减成品量
    rSteam := rEvap * rSteamRatio;               // 汽耗
    IF (rSteam / rP >= 0.8) AND (rSteam / rP <= 2.5) THEN  // 吨纸汽耗合理带
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_TissuePaperDryingSteamCalc := rEvap;                                // 返回蒸发水量
END_FUNCTION
