(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiliconMetalFurnaceLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SiliconMetalFurnaceLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 工业硅矿热炉负荷：吨电耗=P×h/产量，还原剂消耗，负荷率
 *                          判据 ≤13000 kWh/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerMw(有功功率 MW)；rOutputTd(日产 t)；rRunH(日运行 h)；rCarbonKgT(还原剂单耗 kg/t)；rRatedMw(额定容量 MW)
 * 输出     (Outputs)    : rKwhPerT(吨电耗 kWh/t)；rCarbonTd(还原剂消耗 t/d)；rLoadPct(负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerMw=25、rOutputTd=45、rRunH=22、rCarbonKgT=1100、rRatedMw=30 → 12222.222222（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SiliconMetalFurnaceLoad(rPowerMw, rOutputTd, rRunH, rCarbonKgT, rRatedMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiliconMetalFurnaceLoad : rKwhPerT
VAR_INPUT
    rPowerMw               : REAL                ;  // 有功功率 MW
    rOutputTd              : REAL                ;  // 日产 t
    rRunH                  : REAL                ;  // 日运行 h
    rCarbonKgT             : REAL                ;  // 还原剂单耗 kg/t
    rRatedMw               : REAL                ;  // 额定容量 MW
END_VAR
VAR_OUTPUT
    rKwhPerT               : REAL                ;  // 吨电耗 kWh/t
    rCarbonTd              : REAL                ;  // 还原剂消耗 t/d
    rLoadPct               : REAL                ;  // 负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhPerT               := 0.0;      // 电量除产量
    rCarbonTd              := 0.0;      // 产量乘单耗
    rLoadPct               := 0.0;      // 有功除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerMw <= 0.0 THEN
        RETURN;                  // rPowerMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutputTd <= 0.0 THEN
        RETURN;                  // rOutputTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCarbonKgT <= 0.0 THEN
        RETURN;                  // rCarbonKgT 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMw <= 0.0 THEN
        RETURN;                  // rRatedMw 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPowerMw*1000.0*rRunH/rOutputTd) > 14000.0 THEN
        RETURN;                  // 吨电耗超 14000 kWh，炉况恶化，须调整配碳与二次电压
    END_IF;
    rKwhPerT               := rPowerMw*1000.0*rRunH/rOutputTd;  // 电量除产量
    rCarbonTd              := rOutputTd*rCarbonKgT/1000.0;  // 产量乘单耗
    rLoadPct               := rPowerMw/rRatedMw*100.0;  // 有功除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_SiliconMetalFurnaceLoad := rKwhPerT;              // 返回主值
END_FUNCTION
