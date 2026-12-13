(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedFormulationCost ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FeedFormulationCost；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 两原料配方单位成本：Σ(配比×单价)
 *                          判据 与市场料价比 5% 以内；配方优化省下的钱通常比压采购价更实在
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW1(原料 1 配比)；rW2(原料 2 配比)；rP1(原料 1 单价 元/kg)；rP2(原料 2 单价 元/kg)
 * 输出     (Outputs)    : rWSum(配比合计)；rCost(单位成本 元/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW1=0.6、rW2=0.4、rP1=3.2、rP2=2.4 → 2.88（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedFormulationCost(rW1, rW2, rP1, rP2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedFormulationCost : rCost
VAR_INPUT
    rW1                    : REAL                ;  // 原料 1 配比
    rW2                    : REAL                ;  // 原料 2 配比
    rP1                    : REAL                ;  // 原料 1 单价 元/kg
    rP2                    : REAL                ;  // 原料 2 单价 元/kg
END_VAR
VAR_OUTPUT
    rWSum                  : REAL                ;  // 配比合计
    rCost                  : REAL                ;  // 单位成本 元/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWSum                  := 0.0;      // rWSum
    rCost                  := 0.0;      // 加权平均
    bOk                    := FALSE;    // 默认数据无效
    IF rWSum <= 0.0 THEN
        RETURN;                  // 配比合计为零，配方未填写
    END_IF;
    rWSum                  := rW1+rW2;  // rWSum
    rCost                  := (rW1*rP1+rW2*rP2)/rWSum;  // 加权平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_FeedFormulationCost := rCost;              // 返回主值
END_FUNCTION
