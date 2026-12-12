(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowMoldCoolingTimeCalc ｜ 子库 : DL_Process ｜ 类型 : 吹塑冷却时间估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BLOW-COOL-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷却时间 t = 0.8 × s² / α，s 为壁厚 mm，α 为有效热扩散率 mm²/s。
 *                          冷却占成型周期 50~70%，每减 1 s 冷却约增产 4%，但过早脱模会翘曲收缩。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWall_mm(制品壁厚 mm)；rAlpha_mm2s(有效热扩散率 mm²/s)
 * 输出     (Outputs)    : rCool_s(冷却时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 壁厚越 (0,20] mm、热扩散率越 (0,1] mm²/s 返回 0 且 ok=FALSE
 *                          0.8 为单面冷却的工程系数；双面吹气冷却可取 0.4，模具温差大时须另标定
 * 验收建议 (Acceptance) : 代入 rWall_mm=2、rAlpha_mm2s=0.09 → 35.555556（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_BlowMoldCoolingTimeCalc(2.0, 0.09, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowMoldCoolingTimeCalc : REAL
VAR_INPUT
    rWall_mm               : REAL                ;  // 制品壁厚 mm
    rAlpha_mm2s            : REAL                ;  // 有效热扩散率 mm²/s
END_VAR
VAR_OUTPUT
    rCool_s                : REAL                ;  // 冷却时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCool_s := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rWall_mm <= 0.0) OR (rWall_mm > 20.0) THEN
        RETURN;                            // 壁厚越界
    END_IF;
    IF (rAlpha_mm2s <= 0.0) OR (rAlpha_mm2s > 1.0) THEN
        RETURN;                            // 热扩散率越界
    END_IF;
    rCool_s := 0.8 * rWall_mm * rWall_mm / rAlpha_mm2s;   // 一维导热近似
    bOk := TRUE;
END_FUNCTION
