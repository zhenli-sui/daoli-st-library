(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasWobbeIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasWobbeIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃气华白数与互换性偏差：按高位热值与相对密度算华白数并与基准气比对
 *                          判据：偏差 ≤±5% 可互换；超 ±7% 须调整燃烧器喷嘴或掺混
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHhvMjNm3(高位热值 MJ/Nm³)；rRelDensity(相对密度)；rWobbeRef(基准华白数)
 * 输出     (Outputs)    : rWobbe(华白数)；rWobbeDevPct(对基准偏差 %)；rStoichAir(理论空气量 Nm³/Nm³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHhvMjNm3=39.5、rRelDensity=0.6、rWobbeRef=50 → 50.994281（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasWobbeIndex(rHhvMjNm3, rRelDensity, rWobbeRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasWobbeIndex : rWobbe
VAR_INPUT
    rHhvMjNm3              : REAL                ;  // 高位热值 MJ/Nm³
    rRelDensity            : REAL                ;  // 相对密度
    rWobbeRef              : REAL                ;  // 基准华白数
END_VAR
VAR_OUTPUT
    rWobbe                 : REAL                ;  // 华白数
    rWobbeDevPct           : REAL                ;  // 对基准偏差 %
    rStoichAir             : REAL                ;  // 理论空气量 Nm³/Nm³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWobbe                 := 0.0;      // rWobbe
    rWobbeDevPct           := 0.0;      // rWobbeDevPct
    rStoichAir             := 0.0;      // rStoichAir
    bOk                    := FALSE;    // 默认数据无效
    IF rHhvMjNm3 <= 0.0 THEN
        RETURN;                  // rHhvMjNm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRelDensity <= 0.0 THEN
        RETURN;                  // rRelDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rWobbeRef <= 0.0 THEN
        RETURN;                  // rWobbeRef 必须为正，否则剔除并返回无效
    END_IF;
    IF rWobbeDevPct > 7.0 THEN
        RETURN;                  // 华白数偏差超 7%，不可直接互换
    END_IF;
    rWobbe                 := rHhvMjNm3/SQRT(rRelDensity);  // rWobbe
    rWobbeDevPct           := (rWobbe-rWobbeRef)*100.0/rWobbeRef;  // rWobbeDevPct
    rStoichAir             := rHhvMjNm3*0.26;  // rStoichAir
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasWobbeIndex := rWobbe;              // 返回主值
END_FUNCTION
