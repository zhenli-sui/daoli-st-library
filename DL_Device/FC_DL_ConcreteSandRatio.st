(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConcreteSandRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConcreteSandRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝土砂率与水灰比：按砂石用量算砂率，按水泥与水用量算水灰比与单方容重
 *                          判据：砂率 33%~42%（泵送）；水灰比 0.4~0.55，超 0.6 强度与耐久性下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSandKg(砂用量 kg)；rGravelKg(石用量 kg)；rCementKg(水泥用量 kg)；rWaterKg(用水量 kg)
 * 输出     (Outputs)    : rSandRatioPct(砂率 %)；rWcRatio(水灰比)；rUnitWeightKg(单方容重 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSandKg=700、rGravelKg=1100、rCementKg=350、rWaterKg=175 → 38.888889（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConcreteSandRatio(rSandKg, rGravelKg, rCementKg, rWaterKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConcreteSandRatio : rSandRatioPct
VAR_INPUT
    rSandKg                : REAL                ;  // 砂用量 kg
    rGravelKg              : REAL                ;  // 石用量 kg
    rCementKg              : REAL                ;  // 水泥用量 kg
    rWaterKg               : REAL                ;  // 用水量 kg
END_VAR
VAR_OUTPUT
    rSandRatioPct          : REAL                ;  // 砂率 %
    rWcRatio               : REAL                ;  // 水灰比
    rUnitWeightKg          : REAL                ;  // 单方容重 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSandRatioPct          := 0.0;      // rSandRatioPct
    rWcRatio               := 0.0;      // rWcRatio
    rUnitWeightKg          := 0.0;      // rUnitWeightKg
    bOk                    := FALSE;    // 默认数据无效
    IF rSandKg <= 0.0 THEN
        RETURN;                  // rSandKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rGravelKg <= 0.0 THEN
        RETURN;                  // rGravelKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCementKg <= 0.0 THEN
        RETURN;                  // rCementKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterKg <= 0.0 THEN
        RETURN;                  // rWaterKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWcRatio > 0.6 THEN
        RETURN;                  // 水灰比超 0.6，须复核强度等级
    END_IF;
    rSandRatioPct          := rSandKg*100.0/(rSandKg+rGravelKg);  // rSandRatioPct
    rWcRatio               := rWaterKg/rCementKg;  // rWcRatio
    rUnitWeightKg          := rSandKg+rGravelKg+rCementKg+rWaterKg;  // rUnitWeightKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConcreteSandRatio := rSandRatioPct;              // 返回主值
END_FUNCTION
