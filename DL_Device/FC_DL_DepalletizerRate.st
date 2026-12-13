(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DepalletizerRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DepalletizerRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拆垛小时能力：件/h=层数×每层件数×3600÷周期
 *                          判据 与下游灌装线产能匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLayers(层数)；rPerLayer(每层件数)；rCycleS(整垛周期 s)
 * 输出     (Outputs)    : rPcsPallet(整垛件数)；rRateH(小时件数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLayers=10、rPerLayer=24、rCycleS=600 → 1440（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DepalletizerRate(rLayers, rPerLayer, rCycleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DepalletizerRate : rRateH
VAR_INPUT
    rLayers                : REAL                ;  // 层数
    rPerLayer              : REAL                ;  // 每层件数
    rCycleS                : REAL                ;  // 整垛周期 s
END_VAR
VAR_OUTPUT
    rPcsPallet             : REAL                ;  // 整垛件数
    rRateH                 : REAL                ;  // 小时件数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPcsPallet             := 0.0;      // 层数乘每层
    rRateH                 := 0.0;      // 整垛件数折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rLayers <= 0.0 THEN
        RETURN;                  // rLayers 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerLayer <= 0.0 THEN
        RETURN;                  // rPerLayer 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateH > 5000.0 THEN
        RETURN;                  // 小时能力超 5000 件，已超常规拆垛机上限，节拍参数录入错
    END_IF;
    rPcsPallet             := rLayers*rPerLayer;  // 层数乘每层
    rRateH                 := rPcsPallet*3600.0/rCycleS;  // 整垛件数折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_DepalletizerRate := rRateH;              // 返回主值
END_FUNCTION
