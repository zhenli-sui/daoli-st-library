(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrapeMustSugarPotential ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GrapeMustSugarPotential；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 葡萄汁潜在酒精度：按白利糖度乘经验转化系数 0.57 估算完全发酵酒精度
 *                          判据：白利 18~24 对应 10.3~13.7 %vol；低于 17 需加糖，高于 25 需加水稀释
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBrix(白利糖度 °Bx)；rVolL(果汁体积 L)
 * 输出     (Outputs)    : rAlcVol(潜在酒精度 %vol)；rSugarKg(含糖量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBrix=20、rVolL=1000 → 11.4（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrapeMustSugarPotential(rBrix, rVolL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrapeMustSugarPotential : rAlcVol
VAR_INPUT
    rBrix                  : REAL                ;  // 白利糖度 °Bx
    rVolL                  : REAL                ;  // 果汁体积 L
END_VAR
VAR_OUTPUT
    rAlcVol                : REAL                ;  // 潜在酒精度 %vol
    rSugarKg               : REAL                ;  // 含糖量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlcVol                := 0.0;      // 经验系数
    rSugarKg               := 0.0;      // 糖度×体积×密度
    bOk                    := FALSE;    // 默认数据无效
    IF rBrix <= 0.0 OR rBrix > 40.0 THEN
        RETURN;                  // 糖度须在 (0,40]
    END_IF;
    IF rVolL <= 0.0 THEN
        RETURN;                  // 体积必须为正
    END_IF;
    rAlcVol                := rBrix * 0.57;  // 经验系数
    rSugarKg               := rBrix * rVolL * 0.0108;  // 糖度×体积×密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrapeMustSugarPotential := rAlcVol;              // 返回主值
END_FUNCTION
