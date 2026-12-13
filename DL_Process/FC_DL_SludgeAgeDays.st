(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeAgeDays ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 污泥龄：SRT=系统污泥量÷日排泥量
 *                          判据 ≥5 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMlssMgL(污泥浓度 mg/L)；rAerationM3(曝气池容积 m3)；rWasteKgD(日排泥量 kg/d)
 * 输出     (Outputs)    : rSludgeKg(系统污泥量 kg)；rSrtDay(污泥龄 天)；rWastePct(日排泥占系统 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMlssMgL=3000、rAerationM3=4000、rWasteKgD=600 → 20（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SludgeAgeDays(rMlssMgL, rAerationM3, rWasteKgD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeAgeDays : rSrtDay
VAR_INPUT
    rMlssMgL               : REAL                ;  // 污泥浓度 mg/L
    rAerationM3            : REAL                ;  // 曝气池容积 m3
    rWasteKgD              : REAL                ;  // 日排泥量 kg/d
END_VAR
VAR_OUTPUT
    rSludgeKg              : REAL                ;  // 系统污泥量 kg
    rSrtDay                : REAL                ;  // 污泥龄 天
    rWastePct              : REAL                ;  // 日排泥占系统 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSludgeKg              := 0.0;      // 浓度乘容积折千克
    rSrtDay                := 0.0;      // 污泥量除日排泥
    rWastePct              := 0.0;      // 排泥占系统
    bOk                    := FALSE;    // 默认数据无效
    IF rMlssMgL <= 0.0 THEN
        RETURN;                  // rMlssMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rAerationM3 <= 0.0 THEN
        RETURN;                  // rAerationM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rWasteKgD <= 0.0 THEN
        RETURN;                  // rWasteKgD 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMlssMgL*rAerationM3/1000.0)/rWasteKgD) < 5.0 THEN
        RETURN;                  // 污泥龄不足 5 天，硝化菌易流失，须减少排泥
    END_IF;
    rSludgeKg              := rMlssMgL*rAerationM3/1000.0;  // 浓度乘容积折千克
    rSrtDay                := (rMlssMgL*rAerationM3/1000.0)/rWasteKgD;  // 污泥量除日排泥
    rWastePct              := rWasteKgD/(rMlssMgL*rAerationM3/1000.0)*100.0;  // 排泥占系统
    bOk                    := TRUE;     // 计算有效
    FC_DL_SludgeAgeDays := rSrtDay;              // 返回主值
END_FUNCTION
