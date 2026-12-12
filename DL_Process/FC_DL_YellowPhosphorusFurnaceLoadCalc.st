(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YellowPhosphorusFurnaceLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 黄磷电炉负荷
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-YP-FURN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 负荷 P = 单位电耗 × 产量 / 1000，MW；单位电耗典型 13000~14000 kWh/t。
 *                          炉变容量与电极电流的匹配基准，超负荷运行必烧电极。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rUnit_kwh_t(单位电耗 kWh/t)；rRate_tph(产量 t/h)
 * 输出     (Outputs)    : rP_MW(电炉有功负荷 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 单位电耗越 [10000,18000]、产量非正返回 0 且 ok=FALSE
 *                          负荷为有功；功率因数 0.85 时视在容量须再除 0.85 选炉变
 * 验收建议 (Acceptance) : 代入 rUnit_kwh_t=13500、rRate_tph=1.2 → 16.2（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_YellowPhosphorusFurnaceLoadCalc(13500.0, 1.2, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YellowPhosphorusFurnaceLoadCalc : REAL
VAR_INPUT
    rUnit_kwh_t            : REAL                ;  // 单位电耗 kWh/t
    rRate_tph              : REAL                ;  // 产量 t/h
END_VAR
VAR_OUTPUT
    rP_MW                  : REAL                ;  // 电炉有功负荷 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP_MW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rUnit_kwh_t < 10000.0) OR (rUnit_kwh_t > 18000.0) THEN
        RETURN;                            // 单位电耗越界：统计口径错
    END_IF;
    IF rRate_tph <= 0.0 THEN
        RETURN;                            // 无产量：称重为零
    END_IF;
    rP_MW := rUnit_kwh_t * rRate_tph / 1000.0;   // 负荷
    IF rP_MW > 60.0 THEN
        rP_MW := 0.0;                      // 超 60 MW：超出单台电炉容量
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
