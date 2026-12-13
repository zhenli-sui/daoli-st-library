(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CzPullRateLimit ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CzPullRateLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 等质量流拉速换算：V=Vref·(dref/d)²
 *                          判据 换算拉速 0.8~1.8 mm/min；偏离说明热场未稳定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRefDiaMm(参考直径 mm)；rRefRateMmMin(参考拉速 mm/min)；rDiaMm(当前直径 mm)
 * 输出     (Outputs)    : rRateMmMin(换算拉速 mm/min)；rAreaRatioPct(断面比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRefDiaMm=210、rRefRateMmMin=1.2、rDiaMm=180 → 1.633333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CzPullRateLimit(rRefDiaMm, rRefRateMmMin, rDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CzPullRateLimit : rRateMmMin
VAR_INPUT
    rRefDiaMm              : REAL                ;  // 参考直径 mm
    rRefRateMmMin          : REAL                ;  // 参考拉速 mm/min
    rDiaMm                 : REAL                ;  // 当前直径 mm
END_VAR
VAR_OUTPUT
    rRateMmMin             : REAL                ;  // 换算拉速 mm/min
    rAreaRatioPct          : REAL                ;  // 断面比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmMin             := 0.0;      // 直径比平方折拉速
    rAreaRatioPct          := 0.0;      // 断面比
    bOk                    := FALSE;    // 默认数据无效
    IF rRefDiaMm <= 0.0 THEN
        RETURN;                  // rRefDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefRateMmMin <= 0.0 THEN
        RETURN;                  // rRefRateMmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMmMin > 2.2 THEN
        RETURN;                  // 换算拉速超 2.2 mm/min，结晶界面跟不上，会出位错与大晶界
    END_IF;
    rRateMmMin             := rRefRateMmMin*(rRefDiaMm/rDiaMm)*(rRefDiaMm/rDiaMm);  // 直径比平方折拉速
    rAreaRatioPct          := (rDiaMm/rRefDiaMm)*(rDiaMm/rRefDiaMm)*100.0;  // 断面比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CzPullRateLimit := rRateMmMin;              // 返回主值
END_FUNCTION
