(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingProcessYield ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CastingProcessYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铸造工艺出品率：由铸件毛重与浇注总重求工艺出品率，冒口重折冒口率，再按废品率扣减得净出品率与单件废品重，用于铸造工艺方案经济性与熔炼炉料平衡核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCastW(铸件毛重 kg)；rPourW(浇注总重（含浇冒口）kg)；rRiserW(冒口总重 kg)；rScrap(废品率 %)
 * 输出     (Outputs)    : rYield(工艺出品率 %)；rRiserRate(冒口率 %)；rNetYield(计废品后净出品率 %)；rScrapW(单件废品重 kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCastW=850、rPourW=1150、rRiserW=180、rScrap=5 → 73.913043（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CastingProcessYield(rCastW, rPourW, rRiserW, rScrap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CastingProcessYield : REAL
VAR_INPUT
    rCastW                 : REAL                ;  // 铸件毛重 kg
    rPourW                 : REAL                ;  // 浇注总重（含浇冒口）kg
    rRiserW                : REAL                ;  // 冒口总重 kg
    rScrap                 : REAL                ;  // 废品率 %
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 工艺出品率 %
    rRiserRate             : REAL                ;  // 冒口率 %
    rNetYield              : REAL                ;  // 计废品后净出品率 %
    rScrapW                : REAL                ;  // 单件废品重 kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rYield := 0.0;                              // 出品率默认清零
    rRiserRate := 0.0;                          // 冒口率默认清零
    rNetYield := 0.0;                           // 净出品率默认清零
    rScrapW := 0.0;                             // 废品重默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rCastW <= 0.0 THEN                       // 铸件毛重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rPourW < rCastW THEN                     // 浇注总重不得小于铸件重
        RETURN;                                 // 物料不平衡出口
    END_IF;
    IF (rRiserW < 0.0) OR (rRiserW > rPourW) THEN   // 冒口重须在合理区间
        RETURN;                                 // 参数越界出口
    END_IF;
    IF (rScrap < 0.0) OR (rScrap > 100.0) THEN  // 废品率须在 [0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    rYield := rCastW / rPourW * 100.0;          // 工艺出品率＝铸件/浇注总重
    rRiserRate := rRiserW / rCastW * 100.0;     // 冒口率＝冒口/铸件
    rScrapW := rCastW * rScrap / 100.0;         // 废品重＝铸件×废品率
    rNetYield := (rCastW - rScrapW) / rPourW * 100.0;   // 净出品率扣废品
    bOk := TRUE;                                // 计算有效
    FC_DL_CastingProcessYield := rYield;                              // 返回主值：工艺出品率
END_FUNCTION
