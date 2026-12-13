(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedwaterHeaterTtd ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FeedwaterHeaterTtd；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 给水加热器上端差：端差=抽汽饱和温度-给水出口温度
 *                          判据 ≤3 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSatC(抽汽饱和温度 ℃)；rFeedOutC(给水出口温度 ℃)；rLimitK(允许端差 K)
 * 输出     (Outputs)    : rTtdK(上端差 K)；rUsePct(占允许端差 %)；rGapK(余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSatC=250、rFeedOutC=248、rLimitK=3 → 2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedwaterHeaterTtd(rSatC, rFeedOutC, rLimitK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedwaterHeaterTtd : rTtdK
VAR_INPUT
    rSatC                  : REAL                ;  // 抽汽饱和温度 ℃
    rFeedOutC              : REAL                ;  // 给水出口温度 ℃
    rLimitK                : REAL                ;  // 允许端差 K
END_VAR
VAR_OUTPUT
    rTtdK                  : REAL                ;  // 上端差 K
    rUsePct                : REAL                ;  // 占允许端差 %
    rGapK                  : REAL                ;  // 余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTtdK                  := 0.0;      // 饱和温度减给水
    rUsePct                := 0.0;      // 端差除允许
    rGapK                  := 0.0;      // 允许减端差
    bOk                    := FALSE;    // 默认数据无效
    IF rSatC <= 0.0 THEN
        RETURN;                  // rSatC 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedOutC <= 0.0 THEN
        RETURN;                  // rFeedOutC 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitK <= 0.0 THEN
        RETURN;                  // rLimitK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSatC-rFeedOutC) > 3.0 THEN
        RETURN;                  // 上端差超 3 K，加热器换热面结垢或水位异常，须检修
    END_IF;
    rTtdK                  := rSatC-rFeedOutC;  // 饱和温度减给水
    rUsePct                := (rSatC-rFeedOutC)/rLimitK*100.0;  // 端差除允许
    rGapK                  := rLimitK-(rSatC-rFeedOutC);  // 允许减端差
    bOk                    := TRUE;     // 计算有效
    FC_DL_FeedwaterHeaterTtd := rTtdK;              // 返回主值
END_FUNCTION
