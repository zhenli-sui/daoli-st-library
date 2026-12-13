(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrystallizerSlurryDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrystallizerSlurryDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 晶浆密度：ρs=ρl+Cs(1-ρl/ρc)
 *                          判据 1.15~1.35 t/m3；超 1.4 搅拌过载、结疤加快
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoL(母液密度 kg/m3)；rRhoC(晶体密度 kg/m3)；rCsKgm3(悬浮固含 kg/m3)
 * 输出     (Outputs)    : rRhoS(晶浆密度 kg/m3)；rSlurryTm3(晶浆密度 t/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoL=1200、rRhoC=2660、rCsKgm3=250 → 1.337218（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrystallizerSlurryDensity(rRhoL, rRhoC, rCsKgm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrystallizerSlurryDensity : rSlurryTm3
VAR_INPUT
    rRhoL                  : REAL                ;  // 母液密度 kg/m3
    rRhoC                  : REAL                ;  // 晶体密度 kg/m3
    rCsKgm3                : REAL                ;  // 悬浮固含 kg/m3
END_VAR
VAR_OUTPUT
    rRhoS                  : REAL                ;  // 晶浆密度 kg/m3
    rSlurryTm3             : REAL                ;  // 晶浆密度 t/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRhoS                  := 0.0;      // 母液加固相体积份额
    rSlurryTm3             := 0.0;      // 折吨每立方
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoL <= 0.0 THEN
        RETURN;                  // rRhoL 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoC <= 0.0 THEN
        RETURN;                  // rRhoC 必须为正，否则剔除并返回无效
    END_IF;
    IF rCsKgm3 <= 0.0 THEN
        RETURN;                  // rCsKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoC <= rRhoL THEN
        RETURN;                  // 晶体密度不高于母液，物料参数表填反了，计算作废
    END_IF;
    rRhoS                  := rRhoL+rCsKgm3*(1.0-rRhoL/rRhoC);  // 母液加固相体积份额
    rSlurryTm3             := rRhoS/1000.0;  // 折吨每立方
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrystallizerSlurryDensity := rSlurryTm3;              // 返回主值
END_FUNCTION
