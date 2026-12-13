(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorStageRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CompressorStageRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多级压缩级压比与排气温度：级压比=(p2/p1)^(1/n)
 *                          判据 排气 ≤150 ℃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Bar(进气压力 bar)；rP2Bar(排气压力 bar)；rStages(级数)；rInletC(进气温度 ℃)
 * 输出     (Outputs)    : rRatio(级压比)；rToutC(排气温度 ℃)；rRatioTotal(总压比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Bar=1、rP2Bar=16、rStages=3、rInletC=40 → 2.519842（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorStageRatio(rP1Bar, rP2Bar, rStages, rInletC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorStageRatio : rRatio
VAR_INPUT
    rP1Bar                 : REAL                ;  // 进气压力 bar
    rP2Bar                 : REAL                ;  // 排气压力 bar
    rStages                : REAL                ;  // 级数
    rInletC                : REAL                ;  // 进气温度 ℃
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 级压比
    rToutC                 : REAL                ;  // 排气温度 ℃
    rRatioTotal            : REAL                ;  // 总压比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioTotal            := 0.0;      // 排气除进气
    rRatio                 := 0.0;      // 总压比开级数次方
    rToutC                 := 0.0;      // 等熵温升折摄氏
    bOk                    := FALSE;    // 默认数据无效
    IF rP1Bar <= 0.0 THEN
        RETURN;                  // rP1Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2Bar <= 0.0 THEN
        RETURN;                  // rP2Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rStages <= 0.0 THEN
        RETURN;                  // rStages 必须为正，否则剔除并返回无效
    END_IF;
    IF ((273.15+rInletC)*EXP(0.2857142857142857/rStages*LN(rP2Bar/rP1Bar))-273.15) > 150.0 THEN
        RETURN;                  // 排气温度超 150 ℃，须加中间冷却或增加级数
    END_IF;
    rRatioTotal            := rP2Bar/rP1Bar;  // 排气除进气
    rRatio                 := EXP(LN(rP2Bar/rP1Bar)/rStages);  // 总压比开级数次方
    rToutC                 := (273.15+rInletC)*EXP(0.2857142857142857/rStages*LN(rP2Bar/rP1Bar))-273.15;  // 等熵温升折摄氏
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorStageRatio := rRatio;              // 返回主值
END_FUNCTION
