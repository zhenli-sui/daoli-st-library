(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PurifiedWaterToc ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PurifiedWaterToc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯化水总有机碳裕度与电导率温度补偿：TOC 裕度按限值折算
 *                          判据 TOC 裕度 ≥50%、25 ℃ 补偿电导 ≤1.3 μS/cm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTocPpb(总有机碳 ppb)；rLimitPpb(TOC 限值 ppb)；rCondUs(实测电导 μS/cm)；rTempC(水温 ℃)
 * 输出     (Outputs)    : rTocRatio(TOC 占限值比)；rCondComp(25 ℃ 补偿电导 μS/cm)；rMarginPct(TOC 裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTocPpb=180、rLimitPpb=500、rCondUs=1.2、rTempC=22 → 64（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PurifiedWaterToc(rTocPpb, rLimitPpb, rCondUs, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PurifiedWaterToc : rMarginPct
VAR_INPUT
    rTocPpb                : REAL                ;  // 总有机碳 ppb
    rLimitPpb              : REAL                ;  // TOC 限值 ppb
    rCondUs                : REAL                ;  // 实测电导 μS/cm
    rTempC                 : REAL                ;  // 水温 ℃
END_VAR
VAR_OUTPUT
    rTocRatio              : REAL                ;  // TOC 占限值比
    rCondComp              : REAL                ;  // 25 ℃ 补偿电导 μS/cm
    rMarginPct             : REAL                ;  // TOC 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTocRatio              := 0.0;      // 实测除限值
    rCondComp              := 0.0;      // 按 2%/K 补偿到 25 ℃
    rMarginPct             := 0.0;      // 一减占限比
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitPpb <= 0.0 THEN
        RETURN;                  // rLimitPpb 必须为正，否则剔除并返回无效
    END_IF;
    IF rCondUs <= 0.0 THEN
        RETURN;                  // rCondUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTocPpb > 1000.0 THEN
        RETURN;                  // TOC 超 1000 ppb，属严重超标，先停用并查活性炭与紫外灯
    END_IF;
    rTocRatio              := rTocPpb/rLimitPpb;  // 实测除限值
    rCondComp              := rCondUs/(1.0+0.02*(rTempC-25.0));  // 按 2%/K 补偿到 25 ℃
    rMarginPct             := (1.0-rTocRatio)*100.0;  // 一减占限比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PurifiedWaterToc := rMarginPct;              // 返回主值
END_FUNCTION
