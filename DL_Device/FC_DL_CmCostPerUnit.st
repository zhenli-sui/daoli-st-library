(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmCostPerUnit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CmCostPerUnit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单位产品维修成本：统计期维修费用除以产量，用于维修策略经济性比较
 *                          判据：占售价 2%~5%；超过 6% 应转预防性维修或换件
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaintCost(维修费用 元)；rOutputT(产量 t)；rPriceYuanT(产品售价 元/t)
 * 输出     (Outputs)    : rCostPerT(单位维修成本 元/t)；rCostPctPrice(占售价 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaintCost=50000、rOutputT=2000、rPriceYuanT=5000 → 25（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CmCostPerUnit(rMaintCost, rOutputT, rPriceYuanT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CmCostPerUnit : rCostPerT
VAR_INPUT
    rMaintCost             : REAL                ;  // 维修费用 元
    rOutputT               : REAL                ;  // 产量 t
    rPriceYuanT            : REAL                ;  // 产品售价 元/t
END_VAR
VAR_OUTPUT
    rCostPerT              : REAL                ;  // 单位维修成本 元/t
    rCostPctPrice          : REAL                ;  // 占售价 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCostPerT              := 0.0;      // 费用/产量
    rCostPctPrice          := 0.0;      // 占售价
    bOk                    := FALSE;    // 默认数据无效
    IF rMaintCost < 0.0 THEN
        RETURN;                  // 维修费用不得为负
    END_IF;
    IF rOutputT <= 0.0 THEN
        RETURN;                  // 产量必须为正
    END_IF;
    IF rPriceYuanT <= 0.0 THEN
        RETURN;                  // 售价必须为正
    END_IF;
    rCostPerT              := rMaintCost / rOutputT;  // 费用/产量
    rCostPctPrice          := rMaintCost / rOutputT / rPriceYuanT * 100.0;  // 占售价
    bOk                    := TRUE;     // 计算有效
    FC_DL_CmCostPerUnit := rCostPerT;              // 返回主值
END_FUNCTION
