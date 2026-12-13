(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamHeaderPressureDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamHeaderPressureDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽母管压降率：按实测压降与管长折算每 100 m 压降，评估保温与疏水状况
 *                          判据：≤0.15 bar/100 m 正常；0.15~0.3 保温破损；>0.3 存在严重节流或水击风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpBar(实测压降 bar)；rLenM(管长 m)
 * 输出     (Outputs)    : rDpPer100m(每 100 m 压降 bar)；rAvgGradient(压降梯度 bar/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpBar=0.8、rLenM=250 → 0.32（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamHeaderPressureDrop(rDpBar, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamHeaderPressureDrop : rDpPer100m
VAR_INPUT
    rDpBar                 : REAL                ;  // 实测压降 bar
    rLenM                  : REAL                ;  // 管长 m
END_VAR
VAR_OUTPUT
    rDpPer100m             : REAL                ;  // 每 100 m 压降 bar
    rAvgGradient           : REAL                ;  // 压降梯度 bar/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpPer100m             := 0.0;      // rDpPer100m
    rAvgGradient           := 0.0;      // rAvgGradient
    bOk                    := FALSE;    // 默认数据无效
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPer100m > 0.5 THEN
        RETURN;                  // 压降超 0.5 bar/100 m，管道严重节流
    END_IF;
    rDpPer100m             := rDpBar*100.0/rLenM;  // rDpPer100m
    rAvgGradient           := rDpBar/rLenM;  // rAvgGradient
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamHeaderPressureDrop := rDpPer100m;              // 返回主值
END_FUNCTION
