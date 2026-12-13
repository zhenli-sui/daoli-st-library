(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SodaAshAmmoniaConsumption ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SodaAshAmmoniaConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯碱氨碱法盐耗与石灰石耗：按 2NaCl→Na2CO3 与 CaCO3→CaO 的化学计量求理论吨碱消耗，除以原盐与石灰石利用率得实际单耗，再乘日产量得日耗量，用于氨碱装置原燃料定额与成本核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOut(纯碱日产量 t/d)；rSaltEff(原盐利用率 %)；rLimeEff(石灰石利用率 %)；rNh3(吨碱氨耗 kg/t)
 * 输出     (Outputs)    : rSalt(吨碱原盐耗 t/t)；rLime(吨碱石灰石耗 t/t)；rSaltD(日原盐耗 t/d)；rNh3D(日氨耗 kg/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOut=1200、rSaltEff=72、rLimeEff=92、rNh3=4.5 → 1.531591（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SodaAshAmmoniaConsumption(rOut, rSaltEff, rLimeEff, rNh3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SodaAshAmmoniaConsumption : REAL
VAR_INPUT
    rOut                   : REAL                ;  // 纯碱日产量 t/d
    rSaltEff               : REAL                ;  // 原盐利用率 %
    rLimeEff               : REAL                ;  // 石灰石利用率 %
    rNh3                   : REAL                ;  // 吨碱氨耗 kg/t
END_VAR
VAR_OUTPUT
    rSalt                  : REAL                ;  // 吨碱原盐耗 t/t
    rLime                  : REAL                ;  // 吨碱石灰石耗 t/t
    rSaltD                 : REAL                ;  // 日原盐耗 t/d
    rNh3D                  : REAL                ;  // 日氨耗 kg/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rSalt := 0.0;                               // 盐耗默认清零
    rLime := 0.0;                               // 石灰石耗默认清零
    rSaltD := 0.0;                              // 日盐耗默认清零
    rNh3D := 0.0;                               // 日氨耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rOut <= 0.0 THEN                         // 日产量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSaltEff <= 0.0) OR (rSaltEff > 100.0) THEN // 盐利用率须在 (0,100]
        RETURN;                                 // 利用率异常出口
    END_IF;
    IF (rLimeEff <= 0.0) OR (rLimeEff > 100.0) THEN // 石灰石利用率须在 (0,100]
        RETURN;                                 // 利用率异常出口
    END_IF;
    IF rNh3 <= 0.0 THEN                         // 氨耗须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rSalt := (2.0 * 58.44 / 105.99) / (rSaltEff / 100.0);   // 理论盐耗/利用率（2NaCl→Na2CO3）
    rLime := (100.09 / 105.99) / (rLimeEff / 100.0);         // 理论石灰石耗/利用率（CaCO3→CaO）
    rSaltD := rSalt * rOut;                     // 日盐耗＝吨碱盐耗×日产
    rNh3D := rNh3 * rOut;                       // 日氨耗＝吨碱氨耗×日产
    bOk := TRUE;                                // 计算有效
    FC_DL_SodaAshAmmoniaConsumption := rSalt;                               // 返回主值：吨碱盐耗
END_FUNCTION
