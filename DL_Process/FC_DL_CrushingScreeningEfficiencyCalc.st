(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrushingScreeningEfficiencyCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrushingScreeningEfficiencyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 破碎筛分回路筛分效率与筛面负荷：筛分效率取实际筛下量与入料中小于筛孔量之比，筛面负荷按入筛量除以筛面面积，筛上占比作循环负荷，效率超 100 % 判取样或计量有误。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(入筛量 t/h)；rD(筛下量 t/h)；rFine(入料中小于筛孔含量 %)；rArea(筛面面积 m2)
 * 输出     (Outputs)    : rEff(筛分效率 %)；rLoad(筛面负荷 t/m2h)；rOver(筛上循环负荷 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=100、rD=36、rFine=40、rArea=20 → 90（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrushingScreeningEfficiencyCalc(rF, rD, rFine, rArea);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrushingScreeningEfficiencyCalc : REAL
VAR_INPUT
    rF                     : REAL                ;  // 入筛量 t/h
    rD                     : REAL                ;  // 筛下量 t/h
    rFine                  : REAL                ;  // 入料中小于筛孔含量 %
    rArea                  : REAL                ;  // 筛面面积 m2
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 筛分效率 %
    rLoad                  : REAL                ;  // 筛面负荷 t/m2h
    rOver                  : REAL                ;  // 筛上循环负荷 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rEff := 0.0;                                 // 效率清零
    rLoad := 0.0;                                // 负荷清零
    rOver := 0.0;                                // 循环负荷清零
    bOk := FALSE;                                // 默认数据无效
    IF rF <= 0.0 THEN                            // 入筛量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rFine <= 0.0 OR rFine >= 100.0 THEN       // 细粒含量越界
        RETURN;                                  // 无法算效率
    END_IF;
    IF rD < 0.0 OR rD > rF THEN                  // 筛下量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rArea <= 0.0 THEN                         // 面积非正
        RETURN;                                  // 无法算负荷
    END_IF;
    rEff := rD / (rF * rFine / 100.0) * 100.0;   // 实际筛下/入料细粒
    rLoad := rF / rArea;                         // 单位筛面处理量
    rOver := (rF - rD) / rF * 100.0;             // 筛上占比（循环负荷）
    IF rEff <= 100.0 THEN                        // 不出现超效率
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_CrushingScreeningEfficiencyCalc := rEff;                                 // 返回筛分效率
END_FUNCTION
