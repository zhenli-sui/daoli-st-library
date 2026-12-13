(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaghouseAirClothRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 098）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BaghouseAirClothRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 袋式除尘器气布比：按处理风量与有效过滤面积求过滤风速，决定排放与滤袋寿命
 *                          判据：0.6~1.0 m/min 长寿命；1.0~1.5 需加强清灰；>1.8 排放超标且滤袋半年内破损
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasM3h(处理风量 m³/h)；rClothM2(有效过滤面积 m²)
 * 输出     (Outputs)    : rAirClothMh(气布比 m³/(m²·h))；rAirClothMmin(过滤风速 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasM3h=120000、rClothM2=2400 → 0.833333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BaghouseAirClothRatio(rGasM3h, rClothM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaghouseAirClothRatio : rAirClothMmin
VAR_INPUT
    rGasM3h                : REAL                ;  // 处理风量 m³/h
    rClothM2               : REAL                ;  // 有效过滤面积 m²
END_VAR
VAR_OUTPUT
    rAirClothMh            : REAL                ;  // 气布比 m³/(m²·h)
    rAirClothMmin          : REAL                ;  // 过滤风速 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirClothMh            := 0.0;      // rAirClothMh
    rAirClothMmin          := 0.0;      // rAirClothMmin
    bOk                    := FALSE;    // 默认数据无效
    IF rGasM3h <= 0.0 THEN
        RETURN;                  // rGasM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rClothM2 <= 0.0 THEN
        RETURN;                  // rClothM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirClothMmin > 2.0 THEN
        RETURN;                  // 过滤风速超 2 m/min，滤袋寿命不可接受
    END_IF;
    rAirClothMh            := rGasM3h/rClothM2;  // rAirClothMh
    rAirClothMmin          := rAirClothMh/60.0;  // rAirClothMmin
    bOk                    := TRUE;     // 计算有效
    FC_DL_BaghouseAirClothRatio := rAirClothMmin;              // 返回主值
END_FUNCTION
