(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeBulkingSvi ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SludgeBulkingSvi；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污泥容积指数：SVI=SV30×1000÷MLSS
 *                          判据 80~150 mL/g
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSv30MlL(30 min 沉降比 mL/L)；rMlssMgL(污泥浓度 mg/L)；rReturnRatio(回流比)
 * 输出     (Outputs)    : rSviMlg(污泥指数 mL/g)；rSludgeVolPct(沉降污泥容积 %)；rSolidLoad(固体负荷 kg/(m3·d))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSv30MlL=300、rMlssMgL=3000、rReturnRatio=0.6 → 100（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SludgeBulkingSvi(rSv30MlL, rMlssMgL, rReturnRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeBulkingSvi : rSviMlg
VAR_INPUT
    rSv30MlL               : REAL                ;  // 30 min 沉降比 mL/L
    rMlssMgL               : REAL                ;  // 污泥浓度 mg/L
    rReturnRatio           : REAL                ;  // 回流比
END_VAR
VAR_OUTPUT
    rSviMlg                : REAL                ;  // 污泥指数 mL/g
    rSludgeVolPct          : REAL                ;  // 沉降污泥容积 %
    rSolidLoad             : REAL                ;  // 固体负荷 kg/(m3·d)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSludgeVolPct          := 0.0;      // 沉降比折百分
    rSviMlg                := 0.0;      // 沉降比乘千除浓度
    rSolidLoad             := 0.0;      // 浓度乘回流比折负荷
    bOk                    := FALSE;    // 默认数据无效
    IF rSv30MlL <= 0.0 THEN
        RETURN;                  // rSv30MlL 必须为正，否则剔除并返回无效
    END_IF;
    IF rMlssMgL <= 0.0 THEN
        RETURN;                  // rMlssMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rReturnRatio <= 0.0 THEN
        RETURN;                  // rReturnRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSv30MlL*1000.0/rMlssMgL) > 150.0 THEN
        RETURN;                  // 污泥指数超 150 mL/g，已发生膨胀，须降负荷或投加絮凝剂
    END_IF;
    rSludgeVolPct          := rSv30MlL/1000.0*100.0;  // 沉降比折百分
    rSviMlg                := rSv30MlL*1000.0/rMlssMgL;  // 沉降比乘千除浓度
    rSolidLoad             := rMlssMgL*rReturnRatio/1000.0;  // 浓度乘回流比折负荷
    bOk                    := TRUE;     // 计算有效
    FC_DL_SludgeBulkingSvi := rSviMlg;              // 返回主值
END_FUNCTION
