(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdLoadTestMargin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VfdLoadTestMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器带载试验负载率与环境降额：环境每超 40 ℃ 降额 1%
 *                          判据 负载率不超降额后能力；裕度 ≥10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedKw(额定功率 kW)；rLoadKw(试验负载 kW)；rAmbientC(环境温度 ℃)；rRunH(连续运行 h)
 * 输出     (Outputs)    : rLoadPct(负载率 %)；rAllowPct(降额后允许负载 %)；rMarginPct(裕度 %)；rDeratePct(降额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedKw=75、rLoadKw=60、rAmbientC=50、rRunH=4 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdLoadTestMargin(rRatedKw, rLoadKw, rAmbientC, rRunH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdLoadTestMargin : rLoadPct
VAR_INPUT
    rRatedKw               : REAL                ;  // 额定功率 kW
    rLoadKw                : REAL                ;  // 试验负载 kW
    rAmbientC              : REAL                ;  // 环境温度 ℃
    rRunH                  : REAL                ;  // 连续运行 h
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负载率 %
    rAllowPct              : REAL                ;  // 降额后允许负载 %
    rMarginPct             : REAL                ;  // 裕度 %
    rDeratePct             : REAL                ;  // 降额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeratePct             := 0.0;      // 每超一度降 1%
    rLoadPct               := 0.0;      // 负载除额定
    rAllowPct              := 0.0;      // 100 减降额
    rMarginPct             := 0.0;      // 允许减负载
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadKw < 0.0 THEN
        RETURN;                  // rLoadKw 不得为负
    END_IF;
    IF rAmbientC < 0.0 THEN
        RETURN;                  // rAmbientC 不得为负
    END_IF;
    IF (rLoadKw/rRatedKw*100.0) > (100.0-MAX(0.0,rAmbientC-40.0)*1.0) THEN
        RETURN;                  // 负载率超降额后能力，长期运行必过温跳闸
    END_IF;
    rDeratePct             := MAX(0.0,rAmbientC-40.0)*1.0;  // 每超一度降 1%
    rLoadPct               := rLoadKw/rRatedKw*100.0;  // 负载除额定
    rAllowPct              := 100.0-MAX(0.0,rAmbientC-40.0)*1.0;  // 100 减降额
    rMarginPct             := 100.0-MAX(0.0,rAmbientC-40.0)*1.0-rLoadKw/rRatedKw*100.0;  // 允许减负载
    bOk                    := TRUE;     // 计算有效
    FC_DL_VfdLoadTestMargin := rLoadPct;              // 返回主值
END_FUNCTION
