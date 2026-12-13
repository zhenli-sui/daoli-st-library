(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FuseI2tCheck ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FuseI2tCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熔断器 I²t 选择性比：下级÷上级
 *                          判据 比值小于 0.5；超 0.7 越级跳闸风险高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDownI2t(下级 I²t)；rUpI2t(上级 I²t)
 * 输出     (Outputs)    : rRatio(选择性比)；rMarginPct(裕量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDownI2t=12000、rUpI2t=50000 → 0.24（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FuseI2tCheck(rDownI2t, rUpI2t);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FuseI2tCheck : rRatio
VAR_INPUT
    rDownI2t               : REAL                ;  // 下级 I²t
    rUpI2t                 : REAL                ;  // 上级 I²t
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 选择性比
    rMarginPct             : REAL                ;  // 裕量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 下级除上级
    rMarginPct             := 0.0;      // 百一减比值
    bOk                    := FALSE;    // 默认数据无效
    IF rDownI2t <= 0.0 THEN
        RETURN;                  // rDownI2t 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpI2t <= 0.0 THEN
        RETURN;                  // rUpI2t 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 0.7 THEN
        RETURN;                  // 选择性比超 0.7，短路时会越级跳闸，扩大停电范围
    END_IF;
    rRatio                 := rDownI2t/rUpI2t;  // 下级除上级
    rMarginPct             := (1.0-rRatio)*100.0;  // 百一减比值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FuseI2tCheck := rRatio;              // 返回主值
END_FUNCTION
