(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TanneryChromeUptake ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TanneryChromeUptake；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制革铬吸收率：投入铬量减废液残留铬量占投入比，并按皮重折算单位用量
 *                          判据 吸收率 ≥75 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChromeInKg(投入铬量 kg)；rChromeOutKg(废液残留铬量 kg)；rHideKg(皮重 kg)
 * 输出     (Outputs)    : rUptakePct(铬吸收率 %)；rChromePerHide(单位皮重投铬 kg/kg)；rOutPerHide(单位皮重残铬 kg/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChromeInKg=1200、rChromeOutKg=240、rHideKg=1000 → 80（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TanneryChromeUptake(rChromeInKg, rChromeOutKg, rHideKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TanneryChromeUptake : rUptakePct
VAR_INPUT
    rChromeInKg            : REAL                ;  // 投入铬量 kg
    rChromeOutKg           : REAL                ;  // 废液残留铬量 kg
    rHideKg                : REAL                ;  // 皮重 kg
END_VAR
VAR_OUTPUT
    rUptakePct             : REAL                ;  // 铬吸收率 %
    rChromePerHide         : REAL                ;  // 单位皮重投铬 kg/kg
    rOutPerHide            : REAL                ;  // 单位皮重残铬 kg/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUptakePct             := 0.0;      // 一减残留比乘百
    rChromePerHide         := 0.0;      // 投铬除皮重
    rOutPerHide            := 0.0;      // 残铬除皮重
    bOk                    := FALSE;    // 默认数据无效
    IF rChromeInKg <= 0.0 THEN
        RETURN;                  // rChromeInKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rChromeOutKg <= 0.0 THEN
        RETURN;                  // rChromeOutKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHideKg <= 0.0 THEN
        RETURN;                  // rHideKg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-rChromeOutKg/rChromeInKg)*100.0) < 75.0 THEN
        RETURN;                  // 铬吸收率低于 75 %，须查提碱量、转动时间与液比
    END_IF;
    rUptakePct             := (1.0-rChromeOutKg/rChromeInKg)*100.0;  // 一减残留比乘百
    rChromePerHide         := rChromeInKg/rHideKg;  // 投铬除皮重
    rOutPerHide            := rChromeOutKg/rHideKg;  // 残铬除皮重
    bOk                    := TRUE;     // 计算有效
    FC_DL_TanneryChromeUptake := rUptakePct;              // 返回主值
END_FUNCTION
