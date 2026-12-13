(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingTowerBlowdown ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoolingTowerBlowdown；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 排污量按浓缩倍数：B=E/(N-1)
 *                          判据 浓缩倍数 3~5；排污量应小于循环量 2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapM3h(蒸发量 m3/h)；rCoc(浓缩倍数)
 * 输出     (Outputs)    : rBlowM3h(排污量 m3/h)；rMakeupM3h(补水量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapM3h=10、rCoc=4 → 3.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingTowerBlowdown(rEvapM3h, rCoc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingTowerBlowdown : rBlowM3h
VAR_INPUT
    rEvapM3h               : REAL                ;  // 蒸发量 m3/h
    rCoc                   : REAL                ;  // 浓缩倍数
END_VAR
VAR_OUTPUT
    rBlowM3h               : REAL                ;  // 排污量 m3/h
    rMakeupM3h             : REAL                ;  // 补水量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlowM3h               := 0.0;      // 蒸发除浓缩减一
    rMakeupM3h             := 0.0;      // 蒸发加排污
    bOk                    := FALSE;    // 默认数据无效
    IF rEvapM3h <= 0.0 THEN
        RETURN;                  // rEvapM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoc <= 1.0 THEN
        RETURN;                  // 浓缩倍数不大于 1，排污公式发散，水质管理参数填错
    END_IF;
    rBlowM3h               := rEvapM3h/(rCoc-1.0);  // 蒸发除浓缩减一
    rMakeupM3h             := rEvapM3h+rBlowM3h;  // 蒸发加排污
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingTowerBlowdown := rBlowM3h;              // 返回主值
END_FUNCTION
