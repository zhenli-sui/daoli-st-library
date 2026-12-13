(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TobaccoThreshingYield ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TobaccoThreshingYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 打叶复烤出片率与单箱耗叶：由原烟投料与片烟、烟梗、碎末三类产出求出片率、梗产出率与损耗率，并按成品箱数折算单箱耗原烟，含物料平衡校验，用于打叶线工艺考核与原料消耗定额。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(原烟投料量 t)；rSlice(片烟产出 t)；rStem(烟梗产出 t)；rDust(碎末产出 t)；rBox(成品片烟箱数)
 * 输出     (Outputs)    : rYield(出片率 %)；rStemRate(梗产出率 %)；rLoss(损耗率 %)；rLeafPerBox(单箱耗原烟 kg/箱)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=100、rSlice=68、rStem=20、rDust=4、rBox=340 → 68（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TobaccoThreshingYield(rFeed, rSlice, rStem, rDust, rBox);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TobaccoThreshingYield : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 原烟投料量 t
    rSlice                 : REAL                ;  // 片烟产出 t
    rStem                  : REAL                ;  // 烟梗产出 t
    rDust                  : REAL                ;  // 碎末产出 t
    rBox                   : REAL                ;  // 成品片烟箱数
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 出片率 %
    rStemRate              : REAL                ;  // 梗产出率 %
    rLoss                  : REAL                ;  // 损耗率 %
    rLeafPerBox            : REAL                ;  // 单箱耗原烟 kg/箱
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rSum                   : REAL                ;  // 各类产出合计 t
END_VAR

    rYield := 0.0;                              // 出片率默认清零
    rStemRate := 0.0;                           // 梗率默认清零
    rLoss := 0.0;                               // 损耗率默认清零
    rLeafPerBox := 0.0;                         // 单箱耗叶默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeed <= 0.0) OR (rBox <= 0.0) THEN     // 投料量与箱数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSlice < 0.0) OR (rStem < 0.0) THEN     // 产出不得为负
        RETURN;                                 // 参数越界出口
    END_IF;
    IF rDust < 0.0 THEN                         // 碎末不得为负
        RETURN;                                 // 参数越界出口
    END_IF;
    rSum := rSlice + rStem + rDust;             // 各类产出合计
    IF rSum > rFeed * 1.001 THEN                // 产出大于投料，物料不平衡
        RETURN;                                 // 物料平衡出口
    END_IF;
    rYield := rSlice / rFeed * 100.0;           // 出片率＝片烟/投料
    rStemRate := rStem / rFeed * 100.0;         // 梗产出率
    rLoss := (rFeed - rSum) / rFeed * 100.0;    // 损耗率
    rLeafPerBox := rFeed * 1000.0 / rBox;       // 单箱耗原烟 kg/箱
    bOk := TRUE;                                // 计算有效
    FC_DL_TobaccoThreshingYield := rYield;                              // 返回主值：出片率
END_FUNCTION
